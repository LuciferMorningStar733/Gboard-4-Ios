import UIKit
import SwiftUI

public final class KeyboardViewController: UIInputViewController, KeyboardCanvasDelegate {
    #if DEBUG
    var testProxy: UITextDocumentProxy?
    func waitForTestEngine() { _ = engine.suggestSync(token:"ready") }
    func useTestDefaults(_ defaults:UserDefaults) { profile = LocalProfile(defaults) }
    var testCanvas: KeyboardCanvasView { canvasView }
    var testSuggestions: [SuggestionItem] { suggestions }
    #endif
    private var inputProxy: UITextDocumentProxy {
        #if DEBUG
        if let mock = testProxy { return mock }
        #endif
        return textDocumentProxy
    }
    private let layoutSpec = LayoutSpec.loadBundled()
    private let engine = OfflineEngineWrapper()
    private let clipboard = LocalClipboardStore()
    private let gemini = GeminiFixService()
    private var profile = LocalProfile()
    private var stamp: CursorStamp?
    private var pendingEcho: CursorStamp?
    private var sendingLiteral = false
    private var automatic: SuggestionItem?
    private func observeContext() {
        guard !sendingLiteral, let expected = stamp ?? undoStamp else { return }
        let actual = cursor()
        if actual == expected {
            pendingEcho = nil
        } else if pendingEcho == nil || actual != pendingEcho { resetEditing() }
    }
    private var contextRevision = 0
    private var generation = 0
    private var surface: UIHostingController<GlassSurfaceBackdrop>?
    private var undoStamp: CursorStamp?
    private var isSwipeResult = false
    private var swipeInsertion = ""

    private func cursor() -> CursorStamp? {
        let proxy = inputProxy
        guard proxy.selectedText?.isEmpty != false, let before = proxy.documentContextBeforeInput else { return nil }
        return CursorStamp(id:proxy.documentIdentifier,before:String(before.suffix(96)),after:String((proxy.documentContextAfterInput ?? "").prefix(32)))
    }
    private func resetEditing() {
        generation += 1
        stamp = nil
        automatic = nil
        pendingEcho = nil
        lastAutoUndo = nil
        undoStamp = nil
        currentToken = ""
        suggestions = []
        isSwipeResult = false
        swipeInsertion = ""
        rebuildToolbar()
    }
    private var applied:Profile?
    private func applyProfile() {
        let p = profile.value
        activePreset = p.preset
        fineHeightOffset = p.fine
        overrideUserInterfaceStyle = p.activeTheme.isLight ? .light : .dark
        if applied?.customKeys != p.customKeys || applied == nil {
            let resolved = layoutSpec.arranged(p.customKeys)
            canvasView.updateLayout(resolved)
            engine.setLetterCenters(resolved.keys(for:.letters))
        }
        if applied?.correct != p.correct || applied?.swipe != p.swipe || applied?.learn != p.learn ||
            applied?.words != p.words || applied?.pins != p.pins || applied?.rejected != p.rejected {
            engine.configure(p)
        }
        applied = p
        canvasView.hapticStrength = CGFloat(p.hapticStrength ?? 0.6)
        canvasView.swipeEnabled = p.swipe
        canvasView.theme = p.activeTheme
        canvasView.glassStrength = p.amount
        surface?.rootView = GlassSurfaceBackdrop(theme:p.activeTheme,strength:p.amount)
        updateHeightConstraint()
        resetEditing()
    }
    private func learn(_ word:String, prev:String, explicit:Bool = false) {
        guard profile.value.learn, Profile.allowed(word) else { return }
        profile.value.observe(word,after:prev,explicit:explicit)
        if (profile.value.words[word] ?? 0) >= 3 {
            engine.addPersonalWord(word,pinned:profile.value.pins.contains(word))
            engine.recordAcceptance(word)
        }
    }
    private func reject(_ literal:String, _ change:String) {
        guard profile.value.learn, Profile.allowed(literal), profile.value.rejected.count < 512 else { return }
        profile.value.rejected[literal] = change
        engine.recordRejection(typed:literal,rejectedCorrection:change)
    }
    private lazy var translateService = TranslateService(gemini: gemini)

    private var canvasView: KeyboardCanvasView!
    private var toolbarContainer: UIView!
    private var drawerHost: UIHostingController<KeyboardDrawerView>?
    private var toastLabel: UILabel!
    private var heightConstraint: NSLayoutConstraint?

    private var currentToken: String = ""
    private var lastAutoUndo: UndoRecord?
    private var lastShiftTapTime: CFTimeInterval = 0
    private var suggestions: [SuggestionItem] = []
    private var activeDrawer: KeyboardDrawerMode = .none

    private var activePreset: HeightPreset = .compact
    private var fineHeightOffset: CGFloat = 0.0


    public override func viewDidLoad() {
        super.viewDidLoad()

        view.isOpaque = false
        view.backgroundColor = .clear
        // 1. Grouped Liquid Glass backdrop (single surface, not per-key blur)
        let bgHost = UIHostingController(rootView: GlassSurfaceBackdrop(theme:profile.value.activeTheme,strength:profile.value.amount))
        surface = bgHost
        addChild(bgHost)
        bgHost.view.translatesAutoresizingMaskIntoConstraints = false
        bgHost.view.backgroundColor = .clear
        view.addSubview(bgHost.view)
        NSLayoutConstraint.activate([
            bgHost.view.topAnchor.constraint(equalTo: view.topAnchor),
            bgHost.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bgHost.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bgHost.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        bgHost.didMove(toParent: self)

        // 2. Raw multi-touch canvas
        canvasView = KeyboardCanvasView(spec: layoutSpec)
        canvasView.delegate = self
        canvasView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(canvasView)
        NSLayoutConstraint.activate([
            canvasView.topAnchor.constraint(equalTo: view.topAnchor),
            canvasView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            canvasView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            canvasView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
        ])

        // 3. Fixed-height toolbar overlay (never pushes keys down)
        toolbarContainer = UIView()
        toolbarContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbarContainer)
        NSLayoutConstraint.activate([
            toolbarContainer.topAnchor.constraint(equalTo: view.topAnchor),
            toolbarContainer.leadingAnchor.constraint(equalTo: canvasView.leadingAnchor),
            toolbarContainer.trailingAnchor.constraint(equalTo: canvasView.trailingAnchor),
            toolbarContainer.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: layoutSpec.toolbarHeightRatio)
        ])

        // 4. Compact toast banner (for "Image copied — tap Paste" / "GIF copied")
        toastLabel = UILabel()
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        toastLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        toastLabel.textColor = .white
        toastLabel.backgroundColor = UIColor(red: 0.16, green: 0.22, blue: 0.34, alpha: 0.94)
        toastLabel.textAlignment = .center
        toastLabel.layer.cornerRadius = 10
        toastLabel.layer.masksToBounds = true
        toastLabel.alpha = 0
        view.addSubview(toastLabel)
        NSLayoutConstraint.activate([
            toastLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastLabel.topAnchor.constraint(equalTo: toolbarContainer.bottomAnchor, constant: 4),
            toastLabel.heightAnchor.constraint(equalToConstant: 24),
            toastLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 180)
        ])

        applyProfile()
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in self.updateHeightConstraint() },completion:{ _ in self.updateHeightConstraint() })
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        contextRevision &+= 1
        guard canvasView != nil else { return }
        canvasView.returnKeyType = inputProxy.returnKeyType ?? .default
        observeContext()
        gemini.cancelInFlight()
    }

    public override func selectionDidChange(_ textInput:UITextInput?) {
        super.selectionDidChange(textInput)
        contextRevision &+= 1
        if canvasView != nil { observeContext() }
    }

    public override func viewWillDisappear(_ animated:Bool) {
        super.viewWillDisappear(animated)
        closeDrawer()
        resetEditing()
    }

    private func updateHeightConstraint() {
        let isLandscape = traitCollection.verticalSizeClass == .compact || view.bounds.width > 600
        let targetH = layoutSpec.resolvedHeight(preset: activePreset, fineOffsetPt: fineHeightOffset, isLandscape: isLandscape)
        if let c = heightConstraint {
            c.constant = targetH
        } else {
            let c = view.heightAnchor.constraint(equalToConstant: targetH)
            c.priority = UILayoutPriority(999)
            c.isActive = true
            heightConstraint = c
        }
    }

    private func showToast(_ text: String) {
        toastLabel.text = "  \(text)  "
        toastLabel.alpha = 1
        UIView.animate(withDuration: 0.25, delay: 1.6, options: .curveEaseOut) {
            self.toastLabel.alpha = 0
        }
    }

    private func openDrawer(_ mode: KeyboardDrawerMode) {
        if activeDrawer == mode {
            closeDrawer()
            return
        }
        closeDrawer()
        resetEditing()
        activeDrawer = mode
        let opening = cursor()
        let revision = contextRevision
        let drawerView = KeyboardDrawerView(
            mode: mode,
            hasFullAccess: hasFullAccess,
            clipboard: clipboard,
            profile:profile,
            opening:opening,
            applyFix:{ [weak self] preview, remember in
                guard let self, self.contextRevision == revision, let opening, self.hasFullAccess else { return false }
                return self.applyReviewedFix(preview,opening:opening,remember:remember)
            },
            testHaptic: { [weak self] in self?.canvasView.pulse() },
            applySettings: { [weak self] in self?.applyProfile() },
            readyToInsert: { [weak self] in opening != nil && revision == self?.contextRevision && opening == self?.cursor() },
            translateService: translateService,
            onInsertText: { [weak self] text in
                self?.inputProxy.insertText(text)
            },
            onToast: { [weak self] msg in
                self?.showToast(msg)
            },
            onClose: { [weak self] in
                self?.closeDrawer()
            }
        )
        let host = UIHostingController(rootView: drawerView)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear
        view.insertSubview(host.view, belowSubview: toastLabel)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: toolbarContainer.bottomAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: canvasView.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: canvasView.trailingAnchor),
        ])
        host.didMove(toParent: self)
        drawerHost = host
    }

    func applyReviewedFix(_ preview:GeminiFixPreview,opening:CursorStamp,remember:Bool) -> Bool {
        guard let text = FixExcerpt.replacement(preview,stamp:opening,live:cursor()),
              text != preview.original else { return false }
        resetEditing()
        guard cursor() == opening else { return false }
        for _ in preview.original { inputProxy.deleteBackward() }
        inputProxy.insertText(text)
        if remember { profile.value.rememberFix(preview.original,preview.suggested) }
        canvasView.pulse()
        return true
    }

    private func closeDrawer() {
        gemini.cancelInFlight()
        activeDrawer = .none
        if let host = drawerHost {
            host.willMove(toParent: nil)
            host.view.removeFromSuperview()
            host.removeFromParent()
            drawerHost = nil
            rebuildToolbar()
        }
    }

    private func currentContextFingerprint() -> String {
        let before = inputProxy.documentContextBeforeInput ?? ""
        let after = inputProxy.documentContextAfterInput ?? ""
        return "\(before.suffix(48))|\(after.prefix(16))"
    }

    private func previousWordBeforeCurrentToken() -> String {
        guard let context = inputProxy.documentContextBeforeInput else { return "" }
        let before = context.suffix(96)
        let trimmed = before.dropLast(currentToken.count).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
    }

    private func rebuildToolbar() {
        toolbarContainer.subviews.forEach { $0.removeFromSuperview() }
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fill
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        let style = profile.value.activeTheme
        let glass = style.isGlass && !UIAccessibility.isReduceTransparencyEnabled && !UIAccessibility.isDarkerSystemColorsEnabled
        let amount = glass ? CGFloat(profile.value.amount) : 0
        stack.layer.cornerCurve = .continuous
        stack.layer.cornerRadius = min(20,max(11,(activePreset.baseHeightPt+fineHeightOffset)*0.066))
        stack.backgroundColor = UIColor.white.withAlphaComponent(amount * (style.isLight ? 0.83 : 0.15))
        stack.layer.borderColor = UIColor.white.withAlphaComponent(amount*0.88).cgColor
        stack.layer.borderWidth = amount > 0 ? 0.65 : 0
        toolbarContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: toolbarContainer.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: toolbarContainer.bottomAnchor, constant: -4),
            stack.leadingAnchor.constraint(equalTo: toolbarContainer.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: toolbarContainer.trailingAnchor, constant: -4),
        ])

        func icon(_ symbol:String,_ action:Selector,_ name:String,_ width:CGFloat) {
            let button = UIButton(type:.system)
            button.setImage(UIImage(systemName:symbol) ?? UIImage(systemName:"character.book.closed"),for:.normal)
            button.tintColor = profile.value.activeTheme.ink
            button.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize:17,weight:.medium),forImageIn:.normal)
            button.accessibilityLabel = name
            button.addTarget(self,action:#selector(feelControl),for:.touchDown)
            button.addTarget(self,action:action,for:.touchUpInside)
            stack.addArrangedSubview(button)
            button.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:width).isActive = true
        }
        let typing = !suggestions.isEmpty && activeDrawer == .none
        icon("square.grid.2x2.fill",#selector(toggleHeightPreset),"Cycle height",typing ? 0.085 : 0.14)
        icon("doc.on.clipboard",#selector(openClipboardDrawer),"Clipboard",typing ? 0.085 : 0.18)
        icon("sparkles",#selector(openFix),"AI Fix",typing ? 0.085 : 0.18)
        if typing {
            for i in 0..<3 {
                let button = UIButton(type:.system)
                button.tag = i
                button.addTarget(self,action:#selector(feelControl),for:.touchDown)
                button.titleLabel?.font = .systemFont(ofSize:17,weight:i == 0 ? .semibold : .regular)
                if i == 0 {
                    button.backgroundColor = style.ink.withAlphaComponent(style.isLight ? 0.065 : 0.11)
                    button.layer.cornerRadius = stack.layer.cornerRadius
                    button.layer.cornerCurve = .continuous
                }
                button.setTitle(i < suggestions.count ? suggestions[i].word : "",for:.normal)
                button.titleLabel?.adjustsFontSizeToFitWidth = true
                button.titleLabel?.minimumScaleFactor = 0.7
                button.setTitleColor(profile.value.activeTheme.ink,for:.normal)
                button.addTarget(self,action:#selector(didTapSuggestion(_:)),for:.touchUpInside)
                stack.addArrangedSubview(button)
                button.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:0.22).isActive = true
            }
        } else {
            icon("translate",#selector(openTranslateDrawer),"Translate",0.18)
            icon("gearshape.fill",#selector(toggleGlassEffect),"Keyboard settings",0.18)
        }
        let globe = UIButton(type:.system)
        globe.setImage(UIImage(systemName:"globe"),for:.normal)
        globe.tintColor = profile.value.activeTheme.ink
        globe.accessibilityLabel = "Switch keyboard for system dictation"
        globe.addTarget(self,action:#selector(handleInputModeList(from:with:)),for:.allTouchEvents)
        stack.addArrangedSubview(globe)
    }

    // MARK: - KeyboardCanvasDelegate
    public func canvasCursorBegan() {
        resetEditing()
    }

    public func canvasCursorMoved(columns:Int,lines:Int) {
        var offset = columns
        // The proxy exposes text, not the host's visual line fragments.
        // Only cross explicit newlines, using the available local column.
        if lines != 0, let before = inputProxy.documentContextBeforeInput,
           let after = inputProxy.documentContextAfterInput {
            let left = String(before.suffix(1024))
            let rows = (left + String(after.prefix(1024))).components(separatedBy:"\n")
            let prefix = left.components(separatedBy:"\n")
            let row = prefix.count-1
            let target = max(0,min(rows.count-1,row+lines))
            if row != target {
                let start = rows.prefix(target).reduce(0) { $0+$1.count+1 }
                offset += start + min(prefix.last?.count ?? 0,rows[target].count) - left.count
            }
        }
        if offset != 0 { inputProxy.adjustTextPosition(byCharacterOffset:offset) }
    }

    public func canvasDidTapKey(_ key: KeySpec) {
        if stamp != nil && stamp != cursor() { resetEditing() }
        if key.id != "backspace" { lastAutoUndo = nil; undoStamp = nil }
        if isSwipeResult && key.id != "backspace" {
            if key.id.hasPrefix("char_") { inputProxy.insertText(" ") }
            resetEditing()
        }
        switch key.id {
        case "shift":
            let now = CACurrentMediaTime()
            if now - lastShiftTapTime < 0.32 {
                canvasView.shiftState = (canvasView.shiftState == 2) ? 0 : 2
            } else {
                canvasView.shiftState = (canvasView.shiftState == 0) ? 1 : 0
            }
            lastShiftTapTime = now
            return
        case "backspace":
            handleBackspace()
            return
        case "mode_symbols":
            closeDrawer()
            canvasView.page = .symbols
            return
        case "mode_symbols2":
            closeDrawer()
            canvasView.page = .symbols2
            return
        case "mode_letters":
            closeDrawer()
            canvasView.page = .letters
            return
        case "mode_numpad":
            closeDrawer()
            canvasView.page = .numpad
            return
        case "mode_emoji":
            openDrawer(.emojiAndGif)
            return
        case "return_action":
            commitBoundary(separator: "\n")
            return
        case "space":
            commitBoundary(separator: " ")
            return
        default:
            break
        }

        let ch = (key.kind == "char" && canvasView.shiftState > 0) ? key.label.uppercased() : key.label
        if [",","!","?",";"].contains(ch) { commitBoundary(separator:ch); return }
        var prior = cursor()
        if prior == nil, currentToken.isEmpty, inputProxy.selectedText?.isEmpty != false,
           inputProxy.documentContextBeforeInput == nil {
            // Empty fields can return nil until their first edit is reflected.
            prior = CursorStamp(id:inputProxy.documentIdentifier,before:"",after:String((inputProxy.documentContextAfterInput ?? "").prefix(32)))
        }
        sendingLiteral = true
        inputProxy.insertText(ch)
        sendingLiteral = false
        lastAutoUndo = nil
        undoStamp = nil
        if key.kind == "char" && ch.first?.isLetter == true {
            currentToken.append(ch)
            if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
            // UIKit can still return pre-insertion text on this turn. Track the
            // intended suffix, then require an exact live match before deleting.
            let observed = cursor()
            let expected = prior?.appending(ch) ?? observed
            pendingEcho = (observed == nil || observed == prior) ? prior : nil
            if let prior, observed != nil, observed != prior, observed != expected {
                // A bounded host may slide its left context window on insertion.
                // Drop this token rather than guessing when context is truncated.
                resetEditing()
                return
            }
            refreshSuggestionsAsync(expected:expected)
        } else { resetEditing() }
    }

    public func canvasDidLongPressKey(_ key: KeySpec, accent: String) {
        inputProxy.insertText(canvasView.shiftState > 0 ? accent.uppercased() : accent)
        if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
        resetEditing()
    }
    public func canvasDidRequestRepeatBackspace() { handleBackspace() }

    public func canvasDidCommitSwipe(points:[CGPoint],durationMs:Double) {
        guard profile.value.swipe, inputProxy.selectedText?.isEmpty != false else { return }
        let start = cursor()
        // The previous swipe is already in the proxy, even without trailing space.
        let words = (start?.before ?? "").lowercased().split(whereSeparator:{ !$0.isLetter }).suffix(2)
        let prev = words.joined(separator:" ")
        let learned = profile.value.learn ? profile.value.next(words.last.map(String.init) ?? "") : []
        let document = inputProxy.documentIdentifier
        let shift = canvasView.shiftState
        generation += 1
        let ticket = generation
        let decoder = engine
        DispatchQueue.global(qos:.userInitiated).async {
            let decoded = decoder.decodeSwipeSync(points:points,durationMs:durationMs,prevWord:prev,maxOut:8)
            let ranked = decoded.map { item -> SuggestionItem in
                let boost:Float = learned.contains(item.word) ? 0.45 : 0
                return SuggestionItem(word:item.word,score:item.score+boost,autoApply:false)
            }.sorted { $0.score > $1.score }
            let results = Array(ranked.prefix(3))
            DispatchQueue.main.async { [weak self] in
                guard let self, ticket == self.generation, start == self.cursor(),
                      self.inputProxy.documentIdentifier == document, self.inputProxy.selectedText?.isEmpty != false,
                      let top = results.first else { return }
                let prefix = start?.before.last?.isWhitespace == false ? " " : ""
                let word = shift == 2 ? top.word.uppercased() : (shift == 1 ? top.word.capitalized : top.word)
                self.inputProxy.insertText(prefix + word)
                if shift == 1 { self.canvasView.shiftState = 0 }
                self.resetEditing()
                self.currentToken = word
                self.stamp = self.cursor()
                self.isSwipeResult = true
                self.swipeInsertion = prefix + word
                self.suggestions = results
                self.rebuildToolbar()
            }
        }
    }

    private func handleBackspace() {
        if isSwipeResult, let expected = stamp, expected == cursor(), !swipeInsertion.isEmpty,
           expected.before.hasSuffix(swipeInsertion), expected.permits(currentToken) {
            let inserted = swipeInsertion
            resetEditing()
            for _ in inserted { inputProxy.deleteBackward() }
            return
        }
        if let undo = lastAutoUndo, let expected = undoStamp, expected == cursor(),
           expected.before.hasSuffix(undo.appliedWord + undo.trailingSeparator) {
            for _ in 0..<(undo.appliedWord.count + undo.trailingSeparator.count) { inputProxy.deleteBackward() }
            inputProxy.insertText(undo.originalTyped + undo.trailingSeparator)
            reject(undo.originalTyped,undo.appliedWord)
            resetEditing()
            return
        }
        let continuing = stamp != nil && stamp == cursor() && !currentToken.isEmpty
        inputProxy.deleteBackward()
        if continuing {
            currentToken.removeLast()
            refreshSuggestionsAsync(expected:cursor())
        } else { resetEditing() }
    }

    private static let immediateCorrections = [
        "teh":"the", "recieve":"receive", "freind":"friend", "becuase":"because",
        "thsi":"this", "adn":"and", "wiht":"with", "taht":"that", "thnaks":"thanks", "tomorow":"tomorrow", "keybaord":"keyboard",
        "dont":"don't", "cant":"can't", "im":"I'm", "youre":"you're",
        "didnt":"didn't", "inthe":"in the", "alot":"a lot", "thankyou":"thank you"
    ]

    private func correction(for token:String,previous:String) -> String? {
        let p = profile.value
        guard p.correct, !isSwipeResult, !token.isEmpty, token.count <= 28,
              p.rejected[token] == nil, !p.pins.contains(token),
              (p.words[token] ?? 0) < 3 else { return nil }
        if let saved = p.approvedFixes?[token] { return saved }
        if let immediate = Self.immediateCorrections[token] { return immediate }
        let top = automatic ?? engine.boundaryCandidate(token:token,previous:previous)
        guard let top, top.autoApply, top.word != token else { return nil }
        return top.word
    }

    private func commitBoundary(separator:String) {
        let token = currentToken
        let prev = previousWordBeforeCurrentToken()
        let expected = stamp
        let safe = expected != nil && expected == cursor() && expected?.permits(token) == true
        if safe, separator != "\n", let expected,
           let replacement = correction(for:token,previous:prev), cursor() == expected {
            let prefix = String(expected.before.dropLast(token.count))
            let result = CursorStamp(id:expected.id,before:prefix,after:expected.after).appending(replacement + separator)
            resetEditing()
            for _ in token { inputProxy.deleteBackward() }
            inputProxy.insertText(replacement + separator)
            undoStamp = result
            lastAutoUndo = UndoRecord(originalTyped:token,appliedWord:replacement,trailingSeparator:separator,contextFingerprint:currentContextFingerprint())
            return
        }
        inputProxy.insertText(separator)
        let evaluated = automatic != nil || !suggestions.isEmpty
        resetEditing()
        if safe {
            // Do not promote an unevaluated typo just because the worker was late.
            if evaluated || !profile.value.correct { learn(token,prev:prev) }
            let next = profile.value.next(token)
            if !next.isEmpty {
                suggestions = next.map { SuggestionItem(word:$0,score:1,autoApply:false) }
                stamp = cursor()
                rebuildToolbar()
            }
        }
    }

    private func refreshSuggestionsAsync(expected:CursorStamp?) {
        automatic = nil
        generation += 1
        let ticket = generation
        let token = currentToken
        if !suggestions.isEmpty { suggestions = []; rebuildToolbar() }
        guard token.count <= 28, let expected, expected.permits(token) else { resetEditing(); return }
        stamp = expected
        let history = expected.before.dropLast(token.count).split(whereSeparator:{ !$0.isLetter }).suffix(2)
        let prev = history.last.map(String.init) ?? ""
        engine.suggestAsync(token:token,prevWord:history.joined(separator:" ")) { [weak self] items in
            guard let self, self.generation == ticket, self.stamp == expected else { return }
            var ranked = items
            if let known = self.profile.value.approvedFixes?[token] ?? Self.immediateCorrections[token],
               self.profile.value.rejected[token] == nil, !self.profile.value.pins.contains(token),
               (self.profile.value.words[token] ?? 0) < 3 {
                ranked.removeAll { $0.word == known }
                ranked.insert(SuggestionItem(word:known,score:12,autoApply:self.profile.value.correct),at:0)
            }
            self.automatic = ranked.first
            guard self.cursor() == expected || self.pendingEcho != nil else { return }
            var list = ranked
            let literal = SuggestionItem(word:token,score:0,autoApply:false)
            if !list.contains(where:{ $0.word == token }) { list.insert(literal,at:min(1,list.count)) }
            if let next = self.profile.value.next(prev).first(where:{ $0.hasPrefix(token) && $0 != token }) {
                list.removeAll { $0.word == next }
                list.insert(SuggestionItem(word:next,score:10,autoApply:false),at:0)
            }
            self.suggestions = Array(list.prefix(3))
            self.rebuildToolbar()
        }
    }

    @objc private func didTapSuggestion(_ sender:UIButton) {
        guard suggestions.indices.contains(sender.tag), let expected = stamp, expected == cursor(),
              currentToken.isEmpty || expected.permits(currentToken) else { resetEditing(); return }
        let chosen = suggestions[sender.tag].word
        let prev = previousWordBeforeCurrentToken()
        if !isSwipeResult, chosen == currentToken, let alternate = suggestions.first(where:{ $0.word != chosen }) {
            reject(chosen,alternate.word)
        }
        if chosen != currentToken {
            for _ in currentToken { inputProxy.deleteBackward() }
            inputProxy.insertText(chosen)
        }
        inputProxy.insertText(" ")
        learn(chosen,prev:prev,explicit:true)
        resetEditing()
    }

    @objc private func toggleHeightPreset() {
        closeDrawer()
        let all = HeightPreset.allCases
        if let idx = all.firstIndex(of: activePreset) {
            activePreset = all[(idx + 1) % all.count]
            fineHeightOffset = 0
            profile.value.fine = 0
            profile.value.preset = activePreset
            updateHeightConstraint()
            showToast("Height: \(activePreset.title)")
        }
    }

    @objc private func feelControl() { canvasView.pulse() }
    @objc private func openFix() { openDrawer(.fix) }
    @objc private func openClipboardDrawer() {
        openDrawer(.clipboard)
    }
    @objc private func openTranslateDrawer() { openDrawer(.translate) }
    @objc private func toggleGlassEffect() { openDrawer(.settings) }
}
