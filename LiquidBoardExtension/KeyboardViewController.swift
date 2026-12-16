import UIKit
import SwiftUI
import LiquidBoardCore

final class KeyboardViewController: UIInputViewController {
    private let viewModel = KeyboardViewModel()
    private var hostingController: UIHostingController<KeyboardRootView>?
    private var heightConstraint: NSLayoutConstraint?

    private var lastShiftTapTime: TimeInterval = 0
    private var contextRevision: UInt64 = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        viewModel.needsGlobeSwitch = needsInputModeSwitchKey

        let rootView = KeyboardRootView(
            viewModel: viewModel,
            onKeyDown: { [weak self] key, rect in self?.handleKeyDown(key, rect: rect) },
            onKeyTap: { [weak self] key in self?.handleKeyTap(key) },
            onKeyUp: { [weak self] key in self?.handleKeyUp(key) },
            onLongPressTrigger: { [weak self] key, rect in self?.handleLongPress(key, rect: rect) },
            onLongPressSelect: { [weak self] str in self?.handleLongPressSelect(str) },
            onSwipeMoved: { [weak self] _, raw in self?.viewModel.swipeTrail = raw },
            onSwipeEnded: { [weak self] normPts in self?.handleSwipeEnded(normPts) },
            onRepeatBackspace: { [weak self] in self?.performBackspace(allowUndo: false) },
            onCandidateTap: { [weak self] cand in self?.applyCandidate(cand) },
            onUndoTap: { [weak self] in self?.performUndo() },
            onToolbarAction: { [weak self] action in self?.handleToolbarAction(action) },
            onPasteSnippet: { [weak self] text in self?.insertSnippet(text) },
            onPasteSystemClipboard: { [weak self] in self?.pasteSystemClipboard() },
            onRequestManualAIFix: { [weak self] in self?.runManualAIFix() },
            onApplyAIFix: { _ in }
        )

        let host = UIHostingController(rootView: rootView)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        host.didMove(toParent: self)
        hostingController = host

        let hc = view.heightAnchor.constraint(equalToConstant: 256)
        hc.priority = .required
        hc.isActive = true
        heightConstraint = hc
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.reloadSettings()
        syncContextAction()
        updateHeightConstraint()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        updateHeightConstraint()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        contextRevision &+= 1
        syncContextAction()

        // If cursor moved or host truncated/altered text, invalidate undo & stale candidates
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if let undo = viewModel.undoRecord, !undo.isValid(forBeforeCursor: before) {
            viewModel.undoRecord = nil
        }
        refreshCandidatesAsync()
    }

    private func updateHeightConstraint() {
        let w = view.bounds.width > 0 ? view.bounds.width : UIScreen.main.bounds.width
        let isLandscape = UIScreen.main.bounds.width > UIScreen.main.bounds.height
        let targetH = viewModel.sizeConfig.resolvedHeight(forUsableWidth: w, isLandscape: isLandscape)
        if heightConstraint?.constant != targetH {
            heightConstraint?.constant = targetH
        }
    }

    private func syncContextAction() {
        switch textDocumentProxy.returnKeyType {
        case .search, .google, .yahoo:
            viewModel.contextAction = .search
        case .go:
            viewModel.contextAction = .go
        case .done:
            viewModel.contextAction = .done
        case .send:
            viewModel.contextAction = .send
        case .next:
            viewModel.contextAction = .next
        default:
            viewModel.contextAction = .returnKey
        }
    }

    // MARK: - Key Events

    private func handleKeyDown(_ key: KeySpec, rect: CGRect) {
        viewModel.pressedKeyIDs.insert(key.id)
        viewModel.activeKeyPopup = (key, rect)
    }

    private func handleKeyUp(_ key: KeySpec) {
        viewModel.pressedKeyIDs.remove(key.id)
        if viewModel.activeKeyPopup?.key.id == key.id {
            viewModel.activeKeyPopup = nil
        }
    }

    private func handleLongPress(_ key: KeySpec, rect: CGRect) {
        guard !key.longPressOptions.isEmpty else { return }
        viewModel.longPressPopover = (key, rect, key.longPressOptions)
    }

    private func handleLongPressSelect(_ text: String) {
        viewModel.longPressPopover = nil
        contextRevision &+= 1
        textDocumentProxy.insertText(text)
        refreshCandidatesAsync()
    }

    private func handleKeyTap(_ key: KeySpec) {
        viewModel.longPressPopover = nil
        contextRevision &+= 1

        switch key.kind {
        case .character, .operatorRail:
            let ch = (viewModel.shiftState.isUppercased ? (key.shiftedOutput ?? key.output) : key.output)
            // Insert literal keystroke immediately (never blocked by suggestions)
            if ch == "," || ch == "." || ch == "!" || ch == "?" {
                evaluateWordBoundaryAndReplaceIfNeeded(boundary: ch)
            } else {
                viewModel.undoRecord = nil
                textDocumentProxy.insertText(ch)
            }
            if viewModel.shiftState == .shifted && ch.first?.isLetter == true {
                viewModel.shiftState = .off
            }
            refreshCandidatesAsync()

        case .space, .numpadSpace:
            evaluateWordBoundaryAndReplaceIfNeeded(boundary: " ")
            refreshCandidatesAsync()

        case .shift:
            let now = CACurrentMediaTime()
            if now - lastShiftTapTime < 0.32 {
                viewModel.shiftState = .capsLocked
            } else {
                viewModel.shiftState = (viewModel.shiftState == .off) ? .shifted : .off
            }
            lastShiftTapTime = now

        case .backspace:
            performBackspace(allowUndo: true)

        case .modeSwitch:
            if let target = key.targetMode {
                viewModel.mode = target
                viewModel.activeKeyPopup = nil
            }

        case .emoji:
            viewModel.showBanner("Tap Globe key for system Emoji picker")

        case .contextAction:
            evaluateWordBoundaryAndReplaceIfNeeded(boundary: "\n")
            viewModel.isShowingCandidates = false
        }
    }

    private func evaluateWordBoundaryAndReplaceIfNeeded(boundary: String) {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snap = TextContextSnapshot(beforeCursor: before)
        let decision = viewModel.engine.evaluateWordBoundary(
            token: snap.currentToken,
            boundaryString: boundary,
            previousWord: snap.previousWord
        )

        if let replacement = decision.replacement, !snap.currentToken.isEmpty {
            for _ in 0..<snap.currentToken.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(replacement + boundary)
            viewModel.undoRecord = decision.undoRecord
            viewModel.candidates = decision.candidates
            viewModel.isShowingCandidates = true
        } else {
            viewModel.undoRecord = nil
            textDocumentProxy.insertText(boundary)
        }
    }

    private func performBackspace(allowUndo: Bool) {
        contextRevision &+= 1
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if allowUndo, let undo = viewModel.undoRecord, undo.isValid(forBeforeCursor: before) {
            performUndo()
            return
        }
        viewModel.undoRecord = nil
        textDocumentProxy.deleteBackward()
        refreshCandidatesAsync()
    }

    private func performUndo() {
        guard let undo = viewModel.undoRecord else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        guard undo.isValid(forBeforeCursor: before) else {
            viewModel.undoRecord = nil
            return
        }
        for _ in 0..<undo.expectedSuffixBeforeCursor.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(undo.originalToken + undo.boundaryString)
        viewModel.engine.dictionary.recordRejectedCorrection(
            typed: undo.originalToken,
            rejected: undo.replacedToken,
            learningEnabled: viewModel.engine.learningEnabled
        )
        viewModel.undoRecord = nil
        refreshCandidatesAsync()
    }

    private func handleSwipeEnded(_ normPoints: [SwipePoint]) {
        viewModel.swipeTrail = []
        guard viewModel.engine.swipeEnabled else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snap = TextContextSnapshot(beforeCursor: before)
        let cands = viewModel.swipeDecoder.decode(normalizedPath: normPoints, previousWord: snap.previousWord, limit: 3)
        guard let top = cands.first else { return }

        if !before.isEmpty && !before.hasSuffix(" ") && !before.hasSuffix("\n") {
            textDocumentProxy.insertText(" ")
        }
        textDocumentProxy.insertText(top.word + " ")
        viewModel.candidates = cands
        viewModel.isShowingCandidates = true
        contextRevision &+= 1
    }

    private func applyCandidate(_ cand: CorrectionCandidate) {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snap = TextContextSnapshot(beforeCursor: before)
        if !snap.currentToken.isEmpty {
            for _ in 0..<snap.currentToken.count {
                textDocumentProxy.deleteBackward()
            }
            viewModel.engine.dictionary.recordAcceptedCorrection(
                typed: snap.currentToken,
                accepted: cand.word,
                learningEnabled: viewModel.engine.learningEnabled
            )
        }
        textDocumentProxy.insertText(cand.word + " ")
        viewModel.undoRecord = nil
        contextRevision &+= 1
        refreshCandidatesAsync()
    }

    private func refreshCandidatesAsync() {
        guard viewModel.mode == .letters else {
            viewModel.isShowingCandidates = false
            return
        }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snap = TextContextSnapshot(beforeCursor: before)
        let rev = contextRevision
        let req = PendingSuggestionRequest(token: snap.currentToken, contextSnapshotBefore: before, revision: rev)

        if snap.currentToken.isEmpty && viewModel.undoRecord == nil {
            viewModel.isShowingCandidates = false
            return
        }

        viewModel.engine.suggestAsync(
            request: req,
            previousWord: snap.previousWord,
            currentStateProvider: { [weak self] in
                (self?.textDocumentProxy.documentContextBeforeInput ?? "", self?.contextRevision ?? 0)
            },
            completion: { [weak self] results in
                self?.viewModel.candidates = results
                self?.viewModel.isShowingCandidates = !results.isEmpty || self?.viewModel.undoRecord != nil
            }
        )
    }

    private func handleToolbarAction(_ action: ToolbarAction) {
        switch action {
        case .dictationOrSwitch:
            if needsInputModeSwitchKey {
                advanceToNextInputMode()
            } else {
                viewModel.showBanner("Use iOS Globe/Mic key below for Dictation")
            }
        case .clipboard, .translate, .settings, .menu:
            viewModel.activeDrawer = (viewModel.activeDrawer == action) ? nil : action
        }
    }

    private func insertSnippet(_ text: String) {
        contextRevision &+= 1
        textDocumentProxy.insertText(text)
        refreshCandidatesAsync()
    }

    private func pasteSystemClipboard() {
        // Explicit user tap only — never background-polled.
        if let str = UIPasteboard.general.string, !str.isEmpty {
            viewModel.clipboardStore.addSnippet(str)
            insertSnippet(str)
        } else {
            viewModel.showBanner("System clipboard is empty or requires Full Access")
        }
    }

    private func runManualAIFix() {
        guard viewModel.geminiConfig.isEnabled && viewModel.geminiConfig.hasAcceptedDisclosure else {
            viewModel.showBanner("Enable & accept AI Fix disclosure in LiquidBoard app first")
            return
        }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let snippet = String(before.suffix(240)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !snippet.isEmpty else {
            viewModel.showBanner("Type a short snippet first")
            return
        }
        let rev = contextRevision
        let req = GeminiFixRequest(snippet: snippet, contextSnapshotBefore: before, revision: rev)
        viewModel.showBanner("Running Manual AI Fix...")
        viewModel.geminiService.requestManualFix(
            request: req,
            config: viewModel.geminiConfig,
            currentStateProvider: { [weak self] in
                (self?.textDocumentProxy.documentContextBeforeInput ?? "", self?.contextRevision ?? 0)
            },
            completion: { [weak self] result in
                DispatchQueue.main.async {
                    guard let self else { return }
                    switch result {
                    case .success(let fixed):
                        for _ in 0..<snippet.count {
                            self.textDocumentProxy.deleteBackward()
                        }
                        self.textDocumentProxy.insertText(fixed)
                        self.viewModel.activeDrawer = nil
                        self.viewModel.showBanner("AI Fix applied")
                    case .failure(let err):
                        self.viewModel.showBanner("AI Fix unavailable (\(err))")
                    }
                }
            }
        )
    }
}
