import UIKit
import SwiftUI

public final class KeyboardViewController: UIInputViewController, KeyboardCanvasDelegate {
    private let layoutSpec = LayoutSpec.loadBundled()
    private let engine = OfflineEngineWrapper()
    private let clipboard = LocalClipboardStore()
    private let gemini = GeminiFixService()
    private let tenor = TenorGIFService()

    private var canvasView: KeyboardCanvasView!
    private var toolbarContainer: UIView!
    private var drawerHost: UIHostingController<InlineDrawerHostView>?
    private var bannerLabel: UILabel?
    private var heightConstraint: NSLayoutConstraint?

    private var currentToken: String = ""
    private var lastAutoUndo: UndoRecord?
    private var lastShiftTapTime: CFTimeInterval = 0
    private var suggestions: [SuggestionItem] = []

    private var activePreset: HeightPreset = .compact
    private var fineHeightOffset: CGFloat = 0.0
    private var glassEnabled: Bool = true

    public override func viewDidLoad() {
        super.viewDidLoad()

        // 1. Grouped Liquid Glass backdrop (single surface, not per-key blur)
        let bgHost = UIHostingController(rootView: GlassSurfaceBackdrop(glassEnabled: glassEnabled))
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
            canvasView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvasView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        // 3. Fixed-height toolbar overlay (never pushes keys down)
        toolbarContainer = UIView()
        toolbarContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbarContainer)
        NSLayoutConstraint.activate([
            toolbarContainer.topAnchor.constraint(equalTo: view.topAnchor),
            toolbarContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbarContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbarContainer.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: layoutSpec.toolbarHeightRatio)
        ])

        updateHeightConstraint()
        rebuildToolbar()
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in self.updateHeightConstraint() })
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        canvasView.returnKeyType = textDocumentProxy.returnKeyType ?? .default
        // Cursor or host context moved: invalidate any pending autocorrect/undo or in-flight AI Fix
        let fp = currentContextFingerprint()
        if let undo = lastAutoUndo, undo.contextFingerprint != fp {
            lastAutoUndo = nil
        }
        gemini.cancelInFlight()
    }

    private func updateHeightConstraint() {
        let isLandscape = UIScreen.main.bounds.width > UIScreen.main.bounds.height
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

    private func currentContextFingerprint() -> String {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        return "\(before.suffix(48))|\(after.prefix(16))"
    }

    private func previousWordBeforeCurrentToken() -> String {
        guard let before = textDocumentProxy.documentContextBeforeInput else { return "" }
        let trimmed = before.dropLast(currentToken.count).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
    }

    private func rebuildToolbar() {
        toolbarContainer.subviews.forEach { $0.removeFromSuperview() }
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        toolbarContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: toolbarContainer.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: toolbarContainer.bottomAnchor, constant: -4),
            stack.leadingAnchor.constraint(equalTo: toolbarContainer.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: toolbarContainer.trailingAnchor, constant: -8),
        ])

        if !suggestions.isEmpty {
            for (idx, item) in suggestions.prefix(3).enumerated() {
                let btn = UIButton(type: .system)
                btn.setTitle(item.word, for: .normal)
                btn.setTitleColor(.white, for: .normal)
                btn.titleLabel?.font = .systemFont(ofSize: 15, weight: idx == 0 ? .semibold : .regular)
                btn.tag = idx
                btn.addTarget(self, action: #selector(didTapSuggestion(_:)), for: .touchUpInside)
                stack.addArrangedSubview(btn)
            }
        } else {
            let icons: [(String, Selector, String)] = [
                ("square.grid.2x2.fill", #selector(toggleHeightPreset), "Layout Presets"),
                ("doc.on.clipboard", #selector(pasteFromClipboard), "Clipboard Paste"),
                ("translate", #selector(openTranslateHint), "Translate (Host App)"),
                ("gearshape.fill", #selector(toggleGlassEffect), "Toggle Liquid Glass"),
                ("globe", #selector(handleNextKeyboard), "System Dictation / Switch Keyboard")
            ]
            for (sym, sel, label) in icons {
                let btn = UIButton(type: .system)
                btn.setImage(UIImage(systemName: sym), for: .normal)
                btn.tintColor = UIColor(white: 0.92, alpha: 0.95)
                btn.accessibilityLabel = label
                btn.addTarget(self, action: sel, for: .touchUpInside)
                stack.addArrangedSubview(btn)
            }
        }
    }

    // MARK: - KeyboardCanvasDelegate
    public func canvasDidTapKey(_ key: KeySpec) {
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
            canvasView.page = .symbols
            return
        case "mode_symbols2":
            canvasView.page = .symbols2
            return
        case "mode_letters":
            canvasView.page = .letters
            return
        case "mode_numpad":
            canvasView.page = .numpad
            return
        case "mode_emoji":
            openInlineDrawer(.emojiGif)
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

        // Immediate literal insertion independent of suggestion computation
        let ch = (key.kind == "char" && canvasView.shiftState > 0) ? key.label.uppercased() : key.label
        textDocumentProxy.insertText(ch)
        lastAutoUndo = nil

        if key.kind == "char" {
            currentToken.append(ch)
            if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
            refreshSuggestionsAsync()
        } else {
            currentToken = ""
            suggestions = []
            rebuildToolbar()
        }
    }

    public func canvasDidLongPressKey(_ key: KeySpec, accent: String) {
        let out = (canvasView.shiftState > 0) ? accent.uppercased() : accent
        textDocumentProxy.insertText(out)
        currentToken.append(out)
        if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
        refreshSuggestionsAsync()
    }

    public func canvasDidRequestRepeatBackspace() {
        handleBackspace()
    }

    public func canvasDidCommitSwipe(points: [CGPoint], durationMs: Double) {
        let prev = previousWordBeforeCurrentToken()
        let results = engine.decodeSwipeSync(points: points, durationMs: durationMs, prevWord: prev, maxOut: 3)
        guard let top = results.first else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let prefix = (!before.isEmpty && !before.hasSuffix(" ") && !before.hasSuffix("\n")) ? " " : ""
        textDocumentProxy.insertText(prefix + top.word)
        currentToken = ""
        suggestions = results
        rebuildToolbar()
    }

    private func handleBackspace() {
        // One-action undo immediately after an auto-applied correction
        if let undo = lastAutoUndo, undo.contextFingerprint == currentContextFingerprint() {
            let deleteLen = undo.appliedWord.count + undo.trailingSeparator.count
            for _ in 0..<deleteLen { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(undo.originalTyped + undo.trailingSeparator)
            engine.recordRejection(typed: undo.originalTyped, rejectedCorrection: undo.appliedWord)
            lastAutoUndo = nil
            return
        }
        textDocumentProxy.deleteBackward()
        if !currentToken.isEmpty {
            currentToken.removeLast()
            refreshSuggestionsAsync()
        } else {
            suggestions = []
            rebuildToolbar()
        }
    }

    private func commitBoundary(separator: String) {
        let token = currentToken
        let prev = previousWordBeforeCurrentToken()
        currentToken = ""

        if !token.isEmpty {
            let cands = engine.suggestSync(token: token, prevWord: prev, maxOut: 3)
            if let top = cands.first, top.autoApply, top.word != token {
                for _ in 0..<token.count { textDocumentProxy.deleteBackward() }
                textDocumentProxy.insertText(top.word + separator)
                lastAutoUndo = UndoRecord(
                    originalTyped: token,
                    appliedWord: top.word,
                    trailingSeparator: separator,
                    contextFingerprint: currentContextFingerprint()
                )
                suggestions = []
                rebuildToolbar()
                return
            }
        }
        textDocumentProxy.insertText(separator)
        if !token.isEmpty {
            engine.observeBoundaryWord(token, prevWord: prev)
        }
        suggestions = []
        rebuildToolbar()
    }

    private func refreshSuggestionsAsync() {
        let token = currentToken
        let prev = previousWordBeforeCurrentToken()
        guard !token.isEmpty else {
            suggestions = []
            rebuildToolbar()
            return
        }
        engine.suggestAsync(token: token, prevWord: prev) { [weak self] items in
            guard let self, self.currentToken == token else { return }
            self.suggestions = items
            self.rebuildToolbar()
        }
    }

    // MARK: - Toolbar Actions
    @objc private func didTapSuggestion(_ sender: UIButton) {
        guard sender.tag < suggestions.count else { return }
        let chosen = suggestions[sender.tag].word
        let prev = previousWordBeforeCurrentToken()
        if chosen.lowercased() == currentToken.lowercased() && !currentToken.isEmpty {
            if let top = suggestions.first, top.word.lowercased() != chosen.lowercased() {
                engine.recordRejection(typed: currentToken, rejectedCorrection: top.word)
            }
        }
        for _ in 0..<currentToken.count { textDocumentProxy.deleteBackward() }
        textDocumentProxy.insertText(chosen + " ")
        engine.recordAcceptance(chosen, prevWord: prev)
        currentToken = ""
        suggestions = []
        rebuildToolbar()
    }

    @objc private func toggleHeightPreset() {
        let all = HeightPreset.allCases
        if let idx = all.firstIndex(of: activePreset) {
            activePreset = all[(idx + 1) % all.count]
            updateHeightConstraint()
        }
    }

    @objc private func pasteFromClipboard() {
        openInlineDrawer(.clipboard)
    }

    @objc private func openTranslateHint() {
        openInlineDrawer(.translate)
    }

    private func openInlineDrawer(_ drawer: ActiveInlineDrawer) {
        closeInlineDrawer()
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snippet = String(before.suffix(240)).trimmingCharacters(in: .whitespacesAndNewlines)
        let root = InlineDrawerHostView(
            drawer: drawer,
            hasFullAccess: hasFullAccess,
            clipboard: clipboard,
            tenorService: tenor,
            geminiService: gemini,
            initialSnippet: snippet,
            contextFingerprint: currentContextFingerprint(),
            onInsertText: { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            },
            onShowBanner: { [weak self] msg in
                self?.showToastBanner(msg)
            },
            onClose: { [weak self] in
                self?.closeInlineDrawer()
            }
        )
        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: toolbarContainer.bottomAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        host.didMove(toParent: self)
        drawerHost = host
    }

    private func closeInlineDrawer() {
        drawerHost?.willMove(toParent: nil)
        drawerHost?.view.removeFromSuperview()
        drawerHost?.removeFromParent()
        drawerHost = nil
    }

    private func showToastBanner(_ text: String) {
        bannerLabel?.removeFromSuperview()
        let label = UILabel()
        label.text = "  \(text)  "
        label.font = .systemFont(ofSize: 12, weight: .semibold)
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.85)
        label.layer.cornerRadius = 12
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            label.heightAnchor.constraint(equalToConstant: 26)
        ])
        bannerLabel = label
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self, weak label] in
            label?.removeFromSuperview()
            if self?.bannerLabel === label { self?.bannerLabel = nil }
        }
    }

    @objc private func toggleGlassEffect() {
        glassEnabled.toggle()
        canvasView.glassEnabled = glassEnabled
    }

    @objc private func handleNextKeyboard() {
        advanceToNextInputMode()
    }
}
