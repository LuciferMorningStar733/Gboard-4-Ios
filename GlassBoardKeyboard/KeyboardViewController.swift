import UIKit
import SwiftUI

// Detached periods have no field. Return inert values without messaging the
// previous app or inventing a document identity for suggestions and edits.
@MainActor private final class DetachedProxy:NSObject,UITextDocumentProxy {
    let documentIdentifier=UUID()
    var selectedText:String? {nil}
    var documentContextBeforeInput:String? {nil}
    var documentContextAfterInput:String? {nil}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {false}
    func insertText(_ text:String) {}
    func deleteBackward() {}
    func adjustTextPosition(byCharacterOffset offset:Int) {}
    func setMarkedText(_ markedText:String, selectedRange:NSRange) {}
    func unmarkText() {}
}

public final class KeyboardViewController: UIInputViewController, KeyboardCanvasDelegate {
    #if DEBUG
    var testProxy: UITextDocumentProxy?
    var testRequiresAppearance=false
    var testMemoryHeadroom: Int?
    var testThermalState: ProcessInfo.ThermalState?
    var testNeedsInputModeSwitchKey: Bool?
    var testEmojiSuggestionControl:UIButton? {emojiSuggestionButton}
    var testEmojiSuggestionGlyph:String? {emojiOffer?.glyph}
    // Invoke only the telemetry target; hosted tests must not request an OS input-mode switch.
    func testRecordFlightGlobeContact(_ sender:UIButton) {recordFlightGlobeContact(sender)}
    var testGlobeSwitchControl: UIButton? {
        func find(_ v:UIView)->UIButton? {
            if let b=v as? UIButton,b.accessibilityIdentifier=="synapse.input-mode-switch" {return b}
            for child in v.subviews {if let b=find(child){return b}}
            return nil
        }
        return toolbarContainer.flatMap{find($0)}
    }
    var testIdentity:UUID? { documentID }
    func waitForTestEngine() { _ = engine.suggestSync(token:"ready") }
    func holdTestEngine(_ gate:DispatchSemaphore) {engine.holdWorkerForTest(gate)}
    func testNativeSuggestions(_ token:String)->[SuggestionItem] {engine.suggestSync(token:token)}
    func useTestDefaults(_ defaults:UserDefaults) { profile = LocalProfile(defaults) }
    var testStrip:[UIButton] { candidateButtons }
    private(set) var testCandidateStyleUpdates=0
    func testRerenderCandidates() { updateCandidates() }
    func selectForTest(_ tool:BoardTool) { runTool(tool) }
    func useWritingDraftForTest(_ model:WritingDraft) {draft=model}
    var testCanvas: KeyboardCanvasView { canvasView }
    var testSuggestions: [SuggestionItem] { suggestions }
    var testGapSeamMask:UInt32 { gapSeamMask }
    // Simulate a ranking callback replacing the semantic items while
    // preserving the existing UIKit buttons and generation.
    func testInstallCandidateSuggestions(_ items:[SuggestionItem]) {
        suggestions=items
        rebuildToolbar()
    }
    var testAllCandidateControls:[UIButton] {
        func walk(_ root:UIView)->[UIButton] {
            let own=(root as? CandidateTouchButton).map{[$0 as UIButton]} ?? []
            return own+root.subviews.flatMap(walk)
        }
        return walk(toolbarContainer)
    }
    func testInsertDrawerText(_ text:String,document:UUID?,ticket:UInt64?=nil) {
        insertDrawerText(text,document:document,ticket:ticket ?? drawerTicket)
    }
    var testDrawerTicket:UInt64 {drawerTicket}
    var testDrawer:KeyboardDrawerMode {activeDrawer}
    var testHasDraft:Bool {draft != nil}
    #endif
    static func safeID(_ proxy: AnyObject?) -> UUID? {
        guard !(proxy is DetachedProxy) else {return nil}
        let result = GBReadDocumentID(proxy)
        guard result.valid else { return nil }
        return UUID(uuid: result.bytes)
    }
    private var documentID: UUID? { Self.safeID(inputProxy) }
    private static let detached=DetachedProxy()
    private var resolvingProxy=false
    private var appearanceEpoch:UInt64=0
    private var connected:Bool {
        guard !leaving, !resolvingProxy else {return false}
        #if DEBUG
        if testProxy != nil && !testRequiresAppearance {return true}
        #endif
        return visible
    }
    private var inputProxy: UITextDocumentProxy {
        guard connected else {return Self.detached}
        #if DEBUG
        if let mock = testProxy { return mock }
        #endif
        let epoch=appearanceEpoch
        resolvingProxy=true
        defer {resolvingProxy=false}
        guard let proxy=GBCurrentProxy(self) as? UITextDocumentProxy,
              !leaving,epoch==appearanceEpoch else {return Self.detached}
        return proxy
    }
    private let layoutSpec = LayoutSpec.loadBundled()
    // Share the immutable seed within the extension process, even during
    // controller handoffs. Rebind personal words and geometry on ownership change.
    private static let processEngine = OfflineEngineWrapper()
    private static weak var engineOwner: KeyboardViewController?
    private let engine = KeyboardViewController.processEngine
    private var pressureFallback = false
    private var memoryHeadroom: Int {
        #if DEBUG
        if let testMemoryHeadroom { return testMemoryHeadroom }
        #endif
        return Int(clamping: GBMemoryHeadroom())
    }
    private var thermalState: ProcessInfo.ThermalState {
        #if DEBUG
        if let testThermalState { return testThermalState }
        #endif
        return ProcessInfo.processInfo.thermalState
    }
    private var lowMemory: Bool { memoryHeadroom < 8 * 1024 * 1024 }
    private func enterPressureFallback() {
        pressureFallback = true
        flight.event(.pressureFallback,allowed:flightScopeAllowed)
        engine.trimMemory()
        guard isViewLoaded, canvasView != nil else { return }
        refreshMaterial()
        canvasView.releaseGlassPlane()
    }
    public override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        flight.event(.memoryWarning,allowed:flightScopeAllowed)
        enterPressureFallback()
    }
    private let clipboard = LocalClipboardStore()
    private let gemini = GeminiFixService()
    private var profile = LocalProfile()
    private var stamp: CursorStamp?
    private var pendingEcho: CursorStamp?
    private var sendingLiteral = false
    private var manualOnly = false

    private var restoredChoice:UndoRecord?
    private var priorChoices=[String]()
    // A fixed-size window can roll one position during our own insertion.
    // Discard the stale prediction. Only rank for auto-apply on a fresh,
    // exactly matching shift with the complete token and its left boundary.
    @discardableResult private func reanchor(_ live:CursorStamp?, from old:CursorStamp?, inserting:Bool=false) -> Bool {
        guard !isSwipeResult, !currentToken.isEmpty, let live, let old,
              live.id==old.id, live.after==old.after, live.before != old.before,
              live.before.count > currentToken.count,
              old.before.hasSuffix(live.before),live.permits(currentToken) else { return false }
        let shifted = inserting && live.before.count>=20 && old.before.count==live.before.count+1
        manualOnly = manualOnly || !shifted
        // Do not carry gap evidence into a reanchored host context.
        gapSeamMask=0
        pendingEcho=nil
        lastAutoUndo=nil
        undoStamp=nil
        refreshSuggestionsAsync(expected:live)
        return true
    }
    private var automatic: SuggestionItem?
    // A proxy may lag by several keystrokes. Preserve only an outstanding
    // literal sequence in the same field. This never authorizes deletion.
    private func awaitingEcho(_ live:CursorStamp?, expected:CursorStamp) -> Bool {
        guard !isSwipeResult, !currentToken.isEmpty, languageFieldAllowed,
              documentID == expected.id,
              inputProxy.selectedText?.isEmpty != false else { return false }
        if let live { return live == pendingEcho }
        return inputProxy.documentContextBeforeInput == nil &&
            String((inputProxy.documentContextAfterInput ?? "").prefix(32)) == expected.after
    }
    private func observeContext() {
        settleHostConfirmation(final:false)
        if let task=pendingGlide,!glideContextValid(task) {cancelGlide()}
        guard !sendingLiteral, let expected = stamp ?? undoStamp else { return }
        let actual = cursor()
        if actual == expected {
            pendingEcho = nil
        } else if isSwipeResult,Self.matchesCommit(actual,expected,suffix:swipeInsertion) {
            stamp=actual
            pendingEcho=nil
        } else if !awaitingEcho(actual,expected:expected) {
            if !reanchor(actual,from:expected) { resetEditing() }
        }
    }
    private var contextRevision = 0
    private var generation = 0
    private var updatingToolbar=false
    private var undoStamp: CursorStamp?
    // Undo can complete before UIKit's text context acknowledges it. Keep
    // the intended result only for one bounded interval. A real edit, field
    // change, unrelated context or expired ticket cancels the memory event.
    private struct PendingHostConfirmation {
        let mode:CanvasFieldMode
        let epoch:UInt64
        let ticket:Int
        let target:CursorStamp
        let suffix:String
        let echoes:[CursorStamp]
        let deadline:CFTimeInterval
        let finish:(CursorStamp)->Void
    }
    private var pendingHostConfirmation:PendingHostConfirmation?
    private func isConfirmationEcho(_ live:CursorStamp?,echoes:[CursorStamp],document:UUID)->Bool {
        guard languageFieldAllowed else {return false}
        if let live {return echoes.contains{Self.matchesCommit(live,$0,suffix:"")}}
        guard documentID==document,inputProxy.selectedText?.isEmpty != false,
              inputProxy.documentContextBeforeInput==nil else {return false}
        let after=String((inputProxy.documentContextAfterInput ?? "").prefix(32))
        return echoes.contains{$0.id==document && $0.before.isEmpty && $0.after==after}
    }
    private func settleHostConfirmation(final:Bool) {
        guard let task=pendingHostConfirmation else {return}
        guard task.mode.allowsLanguageActions,fieldMode==task.mode,connected,appearanceEpoch==task.epoch,generation==task.ticket,
              CACurrentMediaTime()<=task.deadline,documentID==task.target.id else {
            pendingHostConfirmation=nil
            return
        }
        let live=cursor()
        if let live,Self.matchesCommit(live,task.target,suffix:task.suffix),
           appearanceEpoch==task.epoch,generation==task.ticket,fieldMode==task.mode {
            pendingHostConfirmation=nil
            task.finish(live)
        } else if final || !isConfirmationEcho(live,echoes:task.echoes,document:task.target.id) {
            pendingHostConfirmation=nil
        }
    }
    private func confirmHostEdit(_ target:CursorStamp,suffix:String,epoch:UInt64,echoes:[CursorStamp],
                                 finish:@escaping (CursorStamp)->Void) {
        let mode=fieldMode
        guard mode.allowsLanguageActions,connected,appearanceEpoch==epoch,documentID==target.id else {return}
        if let live=acknowledgedCursor(target,suffix:suffix,epoch:epoch),fieldMode==mode {finish(live);return}
        guard isConfirmationEcho(cursor(),echoes:echoes,document:target.id),fieldMode==mode else {return}
        let ticket=generation
        pendingHostConfirmation=PendingHostConfirmation(mode:mode,epoch:epoch,ticket:ticket,target:target,suffix:suffix,
                                                         echoes:echoes,deadline:CACurrentMediaTime()+0.06,finish:finish)
        // Let the normal host callback resolve immediately; this one retry
        // handles a host that updates its context without a callback.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.035) { [weak self] in
            guard let self,self.pendingHostConfirmation?.ticket==ticket else {return}
            self.settleHostConfirmation(final:true)
        }
    }
    // One in-flight decode per document. Preserve input order even when
    // a second gesture or a space arrives before the worker returns.
    private enum FollowingInput {
        case tap(KeySpec, CGPoint?, TapPoint?, CFTimeInterval?, CFTimeInterval?, Bool)
        case glide([CGPoint], Double, [Double], Float)
        case accent(KeySpec, String)
        case repeatDelete
    }
    private struct PendingGlide {
        let mode:CanvasFieldMode
        let ticket:Int
        let document:UUID
        let anchor:CursorStamp?
        var acknowledgement:CursorStamp?=nil
        var suffix=""
        var extraEcho:CursorStamp?=nil
    }
    private var pendingGlide:PendingGlide?
    private var following:[FollowingInput]=[]
    // During a synchronous drain, an acknowledged same-UUID host edit can
    // invalidate all other already released keys without invalidating fresh
    // touches that actually begin in the new context.
    private var interruptedInputSerial:UInt64=0
    private var drainingInputDepth=0
    private func interruptInput() {interruptedInputSerial &+= 1}
    private func glideContextValid(_ task:PendingGlide)->Bool {
        guard task.mode.allowsLanguageActions,fieldMode==task.mode,task.document==documentID,inputProxy.selectedText?.isEmpty != false,floating==nil else {return false}
        let live=cursor()
        guard fieldMode==task.mode else{return false}
        if live==task.anchor {return true}
        guard let intended=task.acknowledgement else {return false}
        return (task.extraEcho != nil && live==task.extraEcho) || Self.matchesCommit(live,intended,suffix:task.suffix)
    }
    private func cancelGlide() {
        pendingGlide=nil
        following.removeAll(keepingCapacity:false)
    }
    private func enqueue(_ event:FollowingInput) -> Bool {
        guard let task=pendingGlide else {return false}
        guard glideContextValid(task) else {
            cancelGlide()
            return false
        }
        following.append(event)
        return true
    }
    private func resumeInput(_ batch:[FollowingInput]) {
        guard let origin=documentID else {return}
        let epoch=appearanceEpoch,serial=interruptedInputSerial,mode=fieldMode
        drainingInputDepth+=1
        defer{drainingInputDepth-=1}
        for event in batch {
            guard connected, appearanceEpoch==epoch, interruptedInputSerial==serial,documentID==origin else {break}
            reconcileLanguageField()
            guard fieldMode==mode,interruptedInputSerial==serial else {break}
            if enqueue(event) {continue}
            switch event {
            case let .tap(key,contact,tap,queuedAt,spaceTapAt,gapSeam):
                if let queuedAt {
                    let ms=(CACurrentMediaTime()-queuedAt)*1000
                    if profile.value.options.diagnostics {metrics.recordLatency(.swipeBarrier,ms:ms)}
                    flight.record(stage:.swipeBarrier,ms:ms,allowed:flightScopeAllowed && mode.allowsLanguageActions)
                }
                applyKey(key,contact:contact,tap:tap,spaceTapAt:spaceTapAt,gapSeam:gapSeam)
            case let .glide(points,ms,times,aspect): canvasDidCommitSwipe(points:points,durationMs:ms,times:times,aspect:aspect)
            case let .accent(key,accent): canvasDidLongPressKey(key,accent:accent)
            case .repeatDelete: canvasDidRequestRepeatBackspace()
            }
        }
    }
    private var isSwipeResult = false
    private var swipeRevision:(original:String,replacement:String)?
    private var swipeInsertion = ""

    private func cursor() -> CursorStamp? {
        let proxy = inputProxy
        guard let id=Self.safeID(proxy) else {return nil}
        let mode=Self.fieldMode(proxy)
        guard mode != .sensitive,proxy.selectedText?.isEmpty != false,
              let before=proxy.documentContextBeforeInput,Self.fieldMode(proxy)==mode else {return nil}
        let after=String((proxy.documentContextAfterInput ?? "").prefix(32))
        guard connected, Self.safeID(proxy)==id else {return nil}
        return CursorStamp(id:id,before:String(before.suffix(96)),after:after)
    }
    private var taps=[TapPoint]()
    private var contacts=[CGPoint]()
    private var gapSeamMask:UInt32=0
    private func clearContactTrace() {
        contacts.removeAll()
        gapSeamMask=0
    }
    private var spaceStamp:CursorStamp?
    private var spaceTime=0.0
    // A later proxy echo may acknowledge an earlier unconfirmed space
    // rather than the newest one. Do not re-arm within that space streak.
    private struct QuickPeriodScope:Equatable {
        let epoch:UInt64
        let document:UUID
    }
    private var blockedQuickPeriod:QuickPeriodScope?
    private func quickPeriodScope()->QuickPeriodScope? {
        guard languageFieldAllowed,connected,let document=documentID else {return nil}
        return QuickPeriodScope(epoch:appearanceEpoch,document:document)
    }
    private func endQuickPeriodChain() {
        spaceStamp=nil
        blockedQuickPeriod=nil
    }
    private func blockQuickPeriod(_ scope:QuickPeriodScope?) {
        spaceStamp=nil
        if let scope,scope==quickPeriodScope() {blockedQuickPeriod=scope}
    }
    private func quickPeriodLiteralContext(_ last:CursorStamp)->Bool {
        // The existing shell guard recognizes explicit prompts and invokers.
        // Include both the current completed word and its preceding context,
        // because Space is now after that word rather than before it.
        let line=String(last.before.dropLast())
        let tail=line.split(whereSeparator:{$0.isWhitespace}).last.map(String.init) ?? ""
        let before=String(line.dropLast(tail.count))
        return line.withCString{gb_engine_shell_literal_context($0)} ||
            before.withCString{gb_engine_shell_literal_context($0)}
    }
    private let metrics=Metrics.shared
    private let flight=FlightRecorderRuntime.shared
    // Do not read the host again on the fast path or retain its identity in
    // the recorder. Use the already verified transient contact/scope policy.
    private var flightScopeAllowed:Bool {
        visible && connected && activeDrawer == .none && floating==nil && !showingSelection &&
            feedbackDocument != nil && priorFieldMode?.allowsLanguageActions==true
    }
    private func flightAllows(_ scope:CanvasInputScope)->Bool {
        flightScopeAllowed && scope.appearance==appearanceEpoch && scope.document != nil &&
            scope.document==feedbackDocument && scope.fieldMode==priorFieldMode
    }
    private var monitor:Timer?
    private func count(_ change:(inout LocalCounts)->Void) {
        guard profile.value.options.stats,fieldMode != .sensitive else { return }
        change(&metrics.value)
        metrics.schedule()
    }
    private func sampleExtensionMemory() {
        guard profile.value.options.diagnostics || (flight.enabled && flightScopeAllowed) else{return}
        let value=GBReadProcessMemory()
        guard value.valid else{return}
        let stage:ExtensionMemoryStage = activeDrawer == .none ? .typing : activeDrawer == .emojiAndGif ? .emojiGIF : .otherDrawer
        #if targetEnvironment(simulator)
        let simulated=true
        #else
        let simulated=false
        #endif
        if profile.value.options.diagnostics {
            metrics.recordExtensionMemory(stage,rss:UInt64(value.resident),footprint:UInt64(value.footprint),
                                          osVersion:UIDevice.current.systemVersion,simulator:simulated)
        }
        flight.memory(rss:UInt64(value.resident),footprint:UInt64(value.footprint),allowed:flightScopeAllowed)
    }
    private func startMonitor() {
        monitor?.invalidate()
        guard profile.value.options.diagnostics else { return }
        sampleExtensionMemory()
        var last=CACurrentMediaTime()
        monitor=Timer.scheduledTimer(withTimeInterval:0.25,repeats:true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            self.sampleExtensionMemory()
            let now=CACurrentMediaTime(), delay=now-last-0.25
            last=now
            if delay>0.15 {
                self.metrics.value.stalls+=1
                self.metrics.value.worst=max(self.metrics.value.worst,delay)
                self.metrics.schedule()
            }
        }
    }
    private var floating:UIViewController?
    private var draft:(any LocalDraft)?
    private var showingSelection=false
    private var leaving=false
    private var handlingChange=false
    private var editingHost=false
    private var readyForChanges:Bool {
        !leaving && canvasView != nil && toolbarContainer != nil
    }
    private var visible=false
    private var watching=false
    private var feedbackDocument:UUID?

    private func captureCanvasScope(seedFeedback:Bool=true)->CanvasInputScope? {
        guard readyForChanges,connected else {return nil}
        let epoch=appearanceEpoch
        let proxy=inputProxy
        guard !(proxy is DetachedProxy) else {return nil}
        // Take the policy before the existing single identity read; the
        // same capture is repeated on ordered release, so no text or extra
        // document lookup is required on every fast contact.
        let mode=Self.fieldMode(proxy)
        let document=Self.safeID(proxy)
        guard connected,epoch==appearanceEpoch else {return nil}
        // A touch can precede the asynchronous presentation refresh. Seed
        // the observed identity so its first normal callback is not mistaken
        // for a handoff and allowed to cancel this fresh finger.
        if seedFeedback,visible,feedbackDocument==nil,let document {feedbackDocument=document}
        return CanvasInputScope(appearance:epoch,document:document,
                                unknownRevision:document==nil ? contextRevision:nil,
                                fieldMode:mode)
    }

    private func invalidateCanvasScope(syncIdentity:Bool=false) {
        guard readyForChanges else {return}
        if syncIdentity,visible {feedbackDocument=documentID}
        deletionStart=nil
        deletionMode=nil
        preferredColumn=nil
        toastLabel.alpha=0
        let prior=priorFieldMode
        reconcileLanguageField()
        if prior==nil || prior==priorFieldMode {resetEditing()}
    }

    public override func viewWillAppear(_ animated:Bool){
        appearanceEpoch &+= 1
        leaving=false
        visible=false
        super.viewWillAppear(animated)
        pressureFallback=lowMemory
        profile.reload()
        applyProfile()
        canvasView.resumeFeedback()
        if connected { resumeSuggestions() }
    }

    @objc nonisolated private func pasteboardChanged(_ notification:Notification) {
        DispatchQueue.main.async { [weak self] in self?.captureNewCopy() }
    }
    private func captureNewCopy(){
        guard visible,connected, !pressureFallback,
              UserDefaults.standard.bool(forKey:"captureVisible"),hasFullAccess,fieldMode != .sensitive,
              activeDrawer == .none || activeDrawer == .clipboard,
              floating == nil else {return}
        // Headroom can shrink while the asynchronous engine and keyboard
        // surface initialize. Recheck before touching the remote pasteboard.
        guard !lowMemory else { enterPressureFallback(); return }
        let board=UIPasteboard.general
        let id=board.changeCount
        guard id != UserDefaults.standard.integer(forKey:"lastSeenCopy") else {return}
        UserDefaults.standard.set(id,forKey:"lastSeenCopy")
        if clipboard.captureSystemPasteboardOnTap(hasFullAccess:true,allowGIF:false) != nil {
            NotificationCenter.default.post(name:.init("gbHistoryUpdated"),object:nil)
        }
    }

    private func resetOnDocumentChange() {
        guard visible else {return}
        let current=documentID
        guard feedbackDocument != current else {return}
        feedbackDocument=current
        canvasView.suspendFeedback()
        invalidateCanvasScope()
        if visible && !leaving {canvasView.resumeFeedback()}
    }

    private func selectionState(){
        guard canvasView != nil, floating==nil, activeDrawer == .none else {return}
        if showingSelection != (languageFieldAllowed && inputProxy.selectedText?.isEmpty == false) {rebuildToolbar()}
    }

    private func mount<V:View>(_ content:V,inside container:UIView){
        let host=UIHostingController(rootView:content)
        floating=host
        addChild(host)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints=false
        container.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo:container.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo:container.trailingAnchor),
            host.view.topAnchor.constraint(equalTo:container.topAnchor),
            host.view.bottomAnchor.constraint(equalTo:container.bottomAnchor)
        ])
        host.didMove(toParent:self)
    }
    private func dismissFloating(){
        guard let host=floating else {
            // Test-injected or interrupted drafts must also be invalidated.
            draft?.cancel()
            draft=nil
            return
        }
        draft?.cancel()
        draft=nil
        floating=nil
        host.willMove(toParent:nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
        canvasView.swipeEnabled=profile.value.swipe && languageFieldAllowed
        canvasView.options=profile.value.options
        resetEditing()
    }
    @objc private func rewrite(_ sender:UIButton){
        guard reconcileLanguageField(),let snap=SelectionSnapshot(inputProxy,revision:contextRevision) else {
            showToast("Select up to 6,000 characters");return
        }
        let valid:()->Bool = { [weak self] in
            guard let self,self.hasFullAccess,self.languageFieldAllowed,self.floating != nil else {return false}
            return snap == SelectionSnapshot(self.inputProxy,revision:self.contextRevision)
        }
        let tones=["Enhance","Professional","Geeky"]
        guard tones.indices.contains(sender.tag), sender.isDescendant(of:toolbarContainer) else {return}
        let panel=RewritePreview(sample:snap.text,tone:tones[sender.tag],
            access:hasFullAccess,valid:valid,apply:{ [weak self] value in
                guard let self,valid() else {return}
                self.inputProxy.insertText(value)
                self.dismissFloating()
            },setup:{[weak self] in self?.dismissFloating();self?.openDrawer(.fix)},
            close:{[weak self] in self?.dismissFloating()})
        mount(panel,inside:view)
    }
    private func startWriting() {
        guard reconcileLanguageField() else {return}
        guard hasFullAccess,gemini.loadAPIKeyFromKeychain() != nil else {
            if activeDrawer != .fix {openDrawer(.fix)}
            showToast(hasFullAccess ? "Connect Gemini in AI edits" : "Write needs Full Access")
            return
        }
        guard languageFieldAllowed,inputProxy.selectedText?.isEmpty != false,
              let origin=WritingOrigin(inputProxy,revision:contextRevision) else {
            showToast("Place the cursor in a message first")
            return
        }
        dismissFloating()
        closeDrawer()
        resetEditing()
        let session=WritingDraft()
        session.valid = { [weak self, weak session] in
            guard let self,let session,self.draft === session,self.hasFullAccess,
                  self.languageFieldAllowed else {return false}
            return origin == WritingOrigin(self.inputProxy,revision:self.contextRevision)
        }
        session.insert = { [weak self,weak session] text in
            guard let self,let session,session.valid() else {return}
            self.dismissFloating()
            guard self.languageFieldAllowed,origin == WritingOrigin(self.inputProxy,revision:self.contextRevision) else {
                self.showToast("Cursor changed. Nothing inserted.")
                return
            }
            self.inputProxy.insertText(text)
            self.canvasView.pulse()
        }
        draft=session
        canvasView.swipeEnabled=false
        canvasView.options.trackpad=false
        toolbarContainer.subviews.forEach{$0.removeFromSuperview()}
        mount(WritingStrip(model:session,close:{[weak self] in self?.dismissFloating()}),inside:toolbarContainer)
    }
    private func startLive(_ language:TranslateTargetLanguage){
        guard reconcileLanguageField(),hasFullAccess,inputProxy.selectedText?.isEmpty != false else {showToast("Use Translate in a message first");return}
        closeDrawer()
        guard languageFieldAllowed else {return}
        guard let id=documentID else {return}
        let rev=contextRevision
        let start=cursor()
        let after=inputProxy.documentContextAfterInput
        let valid:()->Bool = { [weak self] in
            guard let self,self.draft != nil,self.hasFullAccess,self.languageFieldAllowed,self.contextRevision==rev,
                  self.documentID==id,self.inputProxy.selectedText?.isEmpty != false else {return false}
            return self.cursor()==start && self.inputProxy.documentContextAfterInput==after
        }
        let session=TranslationDraft(target:language,valid:valid)
        draft=session
        canvasView.swipeEnabled=false
        canvasView.options.trackpad=false
        toolbarContainer.subviews.forEach{$0.removeFromSuperview()}
        mount(TranslationStrip(draft:session,insert:{[weak self] in
            guard let self,self.draft === session,valid(),!session.output.isEmpty else {self?.showToast("Cursor changed");return}
            let text=session.output
            self.dismissFloating()
            guard self.languageFieldAllowed,self.documentID==id,self.contextRevision==rev else {return}
            self.inputProxy.insertText(text)
        },close:{[weak self] in self?.dismissFloating()}),inside:toolbarContainer)
    }
    private func liveKey(_ key:KeySpec,_ session:any LocalDraft){
        switch key.id {
        case "shift":canvasView.shiftState = canvasView.shiftState == 0 ? 1 : 0
        case "mode_letters":canvasView.page = .letters
        case "mode_symbols":canvasView.page = .symbols
        case "mode_symbols2":canvasView.page = .symbols2
        case "mode_numpad":canvasView.page = .numpad
        case "mode_emoji":showToast("Close the draft for emoji")
        case "backspace":session.edit(String(session.input.dropLast()))
        case "space":session.edit(session.input+" ")
        case "return_action":session.edit(session.input+"\n")
        default:
            session.edit(session.input+(canvasView.shiftState>0 ? key.label.uppercased() : key.label))
            if canvasView.shiftState==1 {canvasView.shiftState=0}
        }
    }
    public override func viewDidAppear(_ animated:Bool) {
        super.viewDidAppear(animated)
        updateHeightConstraint()
        if profile.value.options.diagnostics { metrics.value.launches+=1; metrics.schedule() }
        guard !leaving, readyForChanges else {return}
        visible=true
        let epoch=appearanceEpoch
        canvasView.resumeFeedback()
        // The initial layout may precede the connected host. Refresh the
        // accessibility snapshot now the actual presentation is live.
        canvasView.setNeedsLayout()
        if !watching {
            NotificationCenter.default.addObserver(self,selector:#selector(pasteboardChanged(_:)),name:UIPasteboard.changedNotification,object:nil)
            watching=true
        }
        startMonitor()
        // Do not query remote text or pasteboard services on the appearance
        // callback stack. A second presentation invalidates all delayed work.
        DispatchQueue.main.async { [weak self] in
            guard let self,self.visible,self.connected,self.appearanceEpoch==epoch else {return}
            self.feedbackDocument=self.documentID
            guard self.visible, self.appearanceEpoch==epoch else {return}
            self.canvasView.returnKeyType=self.inputProxy.returnKeyType ?? .default
            self.reconcileLanguageField()
            self.selectionState()
            self.flight.begin(allowed:self.flightScopeAllowed)
            if !self.profile.value.options.diagnostics {self.sampleExtensionMemory()}
            self.resumeSuggestions()
            self.canvasView.canClick=self.profile.value.options.click && self.hasFullAccess
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.35) { [weak self] in
            guard let self,self.visible,self.appearanceEpoch==epoch else {return}
            self.captureNewCopy()
        }
    }
    private func resetEditing(keepStrip:Bool=false) {
        clearEmojiOffer()
        cancelGlide()
        pendingHostConfirmation=nil
        manualOnly=false
        restoredChoice=nil
        priorChoices=[]
        autoInitial=false
        pendingPeriod=nil
        clearContactTrace()
        taps.removeAll()
        spaceStamp=nil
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
        swipeRevision=nil
        if keepStrip && !swipeStrip && candidateButtons.count==3 {
            // Keep layout and constraints, invalidate every old button now.
            updateCandidates()
        } else {rebuildToolbar()}
    }
    private var applied:Profile?
    private var effectiveTheme:KeyboardTheme {
        let p=profile.value
        return p.options.theme(p.activeTheme,dark:traitCollection.userInterfaceStyle == .dark)
    }
    @objc nonisolated private func materialChanged(_ notification:Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isViewLoaded else { return }
            self.refreshMaterial()
        }
    }
    private func refreshMaterial() {
        guard readyForChanges else {return}
        cachedToolPage=nil
        let p=profile.value
        let amount = !pressureFallback && p.options.allowsGlass(thermalState) ? p.amount : 0
        candidateButtons.removeAll()
        canvasView.theme=effectiveTheme
        canvasView.glassStrength=amount
        canvasView.finish=p.options.finish
        view.backgroundColor=effectiveTheme.base.withAlphaComponent(0.1)
        rebuildToolbar()
    }
    private func applyProfile() {
        let p = profile.value
        if Self.engineOwner !== self {
            Self.engineOwner = self
            applied = nil
        }
        activePreset = p.preset
        fineHeightOffset = p.fine
        overrideUserInterfaceStyle = p.options.mode == .auto ? .unspecified : (effectiveTheme.isLight ? .light : .dark)
        if applied?.geometry != p.geometry || applied?.customKeys != p.customKeys || applied?.options != p.options {
            let resolved = p.layout(layoutSpec)
            canvasView.updateLayout(resolved)
            engine.setLetterCenters(resolved.keys(for:.letters))
        }
        if applied?.options.mixed != p.options.mixed || applied?.correct != p.correct || applied?.swipe != p.swipe || applied?.learn != p.learn ||
            applied?.words != p.words || applied?.pins != p.pins || applied?.rejected != p.rejected {
            engine.configure(p)
        }
        applied = p
        canvasView.hapticStrength = CGFloat(p.hapticStrength ?? 0.6)
        let allowed=reconcileLanguageField()
        canvasView.swipeEnabled = p.swipe && allowed && floating==nil
        canvasView.options=p.options
        if visible {canvasView.canClick=p.options.click && hasFullAccess}
        if view.window != nil { startMonitor() }
        refreshMaterial()
        updateHeightConstraint()
        resetEditing()
    }
    private var canLearn:Bool { profile.value.learn && fieldMode.allowsAutomaticCorrection && documentID != nil }
    private var safeProse:Bool { languageFieldAllowed && documentID != nil }
    private func learn(_ word:String, prev:String, explicit:Bool = false) {
        guard canLearn, Profile.allowed(word) else { return }
        let previousCount=profile.value.words[word]
        let evicted=profile.value.observe(word,after:prev,explicit:explicit)
        if let victim=evicted {
            let current=profile.value
            let lower=victim.lowercased()
            // The native dictionary is casefolded. An independently learned
            // surviving case variant must keep its persisted state.
            let sharesKey=current.words.contains { entry in
                entry.key.lowercased()==lower && (entry.value>=3 || current.pins.contains(entry.key))
            }
            if sharesKey {
                engine.configure(current)
                return
            }
            let seed=current.options.mixed != false ? MixedWords.words.first{$0.lowercased()==lower} : nil
            engine.evictLearnedWord(victim,restoreSeed:seed,ordinary:seed.map{MixedWords.ordinarySeeds.contains($0)}==true)
        }
        if let entry=profile.value.changedNativePersonalEntry(for:word,previousCount:previousCount) {
            engine.updateLearnedWord(entry)
        }
    }
    private func syncRejection(_ literal:String) {
        engine.replaceRejections(typed:literal,corrections:profile.value.rejectionCorrections(for:literal))
    }
    private func reject(_ literal:String, _ change:String) {
        guard canLearn else{return}
        var updated=profile.value
        guard updated.recordRejectedCorrection(literal,change) else{return}
        profile.value=updated
        syncRejection(literal)
    }
    private lazy var translateService = TranslateService(gemini: gemini)

    private var canvasView: KeyboardCanvasView!
    private var toolbarContainer: UIView!
    private var drawerHost: UIHostingController<KeyboardDrawerView>?
    private var toastLabel: UILabel!
    private var heightConstraint: NSLayoutConstraint?

    private var autoInitial=false
    private var pendingPeriod:(stamp:CursorStamp,typed:String,replacement:String)?
    // A host can keep its document UUID and text while changing input
    // traits. No correction, learned choice, prediction, shortcut or swipe
    // may cross into a literal/sensitive field on the strength of that UUID.
    static func fieldMode(_ proxy:UITextDocumentProxy)->CanvasFieldMode {
        if proxy.isSecureTextEntry==true {return .sensitive}
        let type:UITextContentType?=proxy.textContentType ?? nil
        if type == .password || type == .newPassword || type == .oneTimeCode ||
            type == .creditCardNumber || type == .creditCardSecurityCode ||
            type == .creditCardExpiration || type == .creditCardExpirationMonth ||
            type == .creditCardExpirationYear || type == .username {return .sensitive}
        if type == .emailAddress || type == .telephoneNumber || type == .URL {return .literal}
        switch proxy.keyboardType ?? .default {
        case .URL,.emailAddress,.numberPad,.decimalPad,.phonePad,.asciiCapableNumberPad,.namePhonePad:return .literal
        default:
            // UIKit's explicit .no disables unsolicited replacement, not
            // manual word selection. A silent trait transition is a new
            // scope even if the host keeps its document UUID and cursor.
            return proxy.autocorrectionType == .no ? .manualProse : .prose
        }
    }
    private var fieldMode:CanvasFieldMode { Self.fieldMode(inputProxy) }
    private var languageFieldAllowed:Bool { fieldMode.allowsLanguageActions }
    private var automaticCorrectionAllowed:Bool { fieldMode.allowsAutomaticCorrection }
    private var priorFieldMode:CanvasFieldMode?
    @discardableResult private func reconcileLanguageField()->Bool {
        let mode=fieldMode
        let allowed=mode.allowsLanguageActions
        if priorFieldMode != mode {
            if !allowed {flight.close()}
            let changed=priorFieldMode != nil
            priorFieldMode=mode
            if readyForChanges {
                canvasView.swipeEnabled=allowed && profile.value.swipe && floating==nil
                if changed || !allowed {
                    // Cancel the old field's released/swipe queue as a unit.
                    // A newly received literal key is still handled below.
                    interruptInput()
                    engine.cancelPendingRanking()
                    if changed {
                        // A silent trait transition is also a new context for
                        // delayed AI/manual drawer callbacks, not only typing.
                        contextRevision &+= 1
                        gemini.cancelInFlight()
                        if floating != nil || draft != nil {dismissFloating()}
                        if activeDrawer != .none {closeDrawer()}
                        cachedToolPage=nil
                        canvasView.setNeedsLayout()
                    }
                    deletionStart=nil
                    deletionMode=nil
                    preferredColumn=nil
                    endQuickPeriodChain()
                    resetEditing()
                }
            }
        }
        return allowed
    }
    private var currentToken: String = ""
    private var lastAutoUndo: UndoRecord?
    private var lastShiftTapTime: CFTimeInterval = 0
    private var suggestions: [SuggestionItem] = []
    private var activeDrawer: KeyboardDrawerMode = .none

    private var activePreset: HeightPreset = .compact
    private var fineHeightOffset: CGFloat = 0.0


    public override func viewDidLoad() {
        super.viewDidLoad()
        pressureFallback = lowMemory
        (view as? UIInputView)?.allowsSelfSizing = true

        view.isOpaque = false
        view.backgroundColor = .clear
        // Keep the ordinary typing surface UIKit-only. The canvas paints its
        // existing tint and gradients in the same backing store as the keycaps.
        // 2. Raw multi-touch canvas
        canvasView = KeyboardCanvasView(spec: layoutSpec)
        canvasView.delegate = self
        canvasView.inputScope = { [weak self] in self?.captureCanvasScope() }
        canvasView.accessibilityInputScope = { [weak self] in self?.captureCanvasScope(seedFeedback:false) }
        canvasView.inputScopeInvalidated = { [weak self] in self?.invalidateCanvasScope(syncIdentity:true) }
        canvasView.flightRecorderEnabled={ [weak self] in self?.flight.enabled==true }
        canvasView.flightRecorderLatency={ [weak self] stage,ms,scope in
            guard let self else{return}
            self.flight.record(stage:stage,ms:ms,allowed:self.flightAllows(scope))
        }
        canvasView.flightRecorderEvent={ [weak self] event,scope in
            guard let self else{return}
            self.flight.event(event,allowed:self.flightAllows(scope))
        }
        let bottom=canvasView.bottomAnchor.constraint(equalTo:view.bottomAnchor)
        bottom.priority = .defaultHigh
        canvasView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(canvasView)
        NSLayoutConstraint.activate([
            canvasView.topAnchor.constraint(equalTo: view.topAnchor),
            bottom,
            canvasView.heightAnchor.constraint(lessThanOrEqualToConstant:344),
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
            toolbarContainer.heightAnchor.constraint(equalTo: canvasView.heightAnchor, multiplier: layoutSpec.toolbarHeightRatio)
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
        NotificationCenter.default.addObserver(self,selector:#selector(materialChanged(_:)),name:ProcessInfo.thermalStateDidChangeNotification,object:nil)
        for event in [UIAccessibility.reduceTransparencyStatusDidChangeNotification,UIAccessibility.darkerSystemColorsStatusDidChangeNotification] {
            NotificationCenter.default.addObserver(self,selector:#selector(materialChanged(_:)),name:event,object:nil)
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller:KeyboardViewController, _:UITraitCollection) in
            controller.refreshMaterial()
        }
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition:nil,completion:{ [weak self] _ in
            guard let self,self.readyForChanges,self.resizeBar==nil else {return}
            self.updateHeightConstraint()
            self.canvasView.setNeedsLayout()
        })
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        contextRevision &+= 1
        guard readyForChanges, connected, !handlingChange, !editingHost else {return}
        handlingChange=true
        defer {handlingChange=false}
        if draft != nil {dismissFloating()}
        resetOnDocumentChange()
        let allowed=reconcileLanguageField()
        selectionState()

        canvasView.returnKeyType = inputProxy.returnKeyType ?? .default
        if !allowed {gemini.cancelInFlight();return}
        observeContext()
        if visible { resumeSuggestions() }
        gemini.cancelInFlight()
    }

    public override func selectionDidChange(_ textInput:UITextInput?) {
        super.selectionDidChange(textInput)
        contextRevision &+= 1
        guard readyForChanges, connected, !handlingChange, !editingHost else {return}
        handlingChange=true
        defer {handlingChange=false}
        if draft != nil {dismissFloating()}
        resetOnDocumentChange()
        let allowed=reconcileLanguageField()
        selectionState()
        if !allowed {gemini.cancelInFlight();return}
        if let p=pendingPeriod,p.stamp != cursor(){pendingPeriod=nil}
        if canvasView != nil { observeContext(); if visible { resumeSuggestions() } }
    }

    public override func viewWillDisappear(_ animated:Bool) {
        clearEmojiOffer()
        flight.close()
        leaving=true
        visible=false
        appearanceEpoch &+= 1
        contextRevision &+= 1
        cancelGlide()
        super.viewWillDisappear(animated)
        feedbackDocument=nil
        canvasView?.suspendFeedback()
        gemini.cancelInFlight()
        if resizeBar != nil { saveResize() }
        if Self.engineOwner === self {engine.trimMemory()}
        dismissFloating()
        monitor?.invalidate()
        if profile.value.options.stats || profile.value.options.diagnostics || profile.value.options.adapt { metrics.save() }
        closeDrawer()
        resetEditing()
    }

    public override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if resizeBar == nil, heightConstraint != nil { updateHeightConstraint() }
        // Face ID normally supplies the switcher itself. Re-evaluate the
        // documented system property across layout/host transitions.
        if readyForChanges,cachedSwitchRequirement != requiresOwnSwitchKey { rebuildToolbar() }
    }

    private func updateHeightConstraint() {
        let isLandscape = traitCollection.verticalSizeClass == .compact || (traitCollection.verticalSizeClass == .unspecified && view.bounds.width > 600)
        let targetH = layoutSpec.resolvedHeight(preset: activePreset, fineOffsetPt: fineHeightOffset, isLandscape: isLandscape)
        if let c = heightConstraint {
            if !c.isActive { c.isActive = true }
            if c.constant != targetH { c.constant = targetH }
            if resizeBar != nil { updateResizeLabel() }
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

    @objc private func openMenu() { openDrawer(.tools) }
    @objc private func chooseTool(_ sender:UIButton) {
        let tools=profile.value.options.tools
        guard tools.indices.contains(sender.tag),sender.isDescendant(of:toolbarContainer) else {return}
        runTool(tools[sender.tag])
    }
    private func runTool(_ tool:BoardTool) {
        switch tool {
        case .height: beginResize()
        case .hide: dismissKeyboard()
        case .info,.shortcuts: openDrawer(.personal)
        case .translate: openDrawer(.translate)
        case .write: startWriting()
        case .ai: openDrawer(.fix)
        case .clipboard: openDrawer(.clipboard)
        case .gif: openDrawer(.gif)
        case .emoji: openDrawer(.emojiAndGif)
        }
    }
    private var drawerTicket:UInt64=0
    private var drawerModeAtOpen:CanvasFieldMode?
    private func insertDrawerText(_ text:String,document:UUID?,ticket:UInt64) {
        reconcileLanguageField()
        settleHostConfirmation(final:true)
        // User-selected emoji/snippets are direct insertions, never learned
        // or autocorrected. Repeated taps stay in the same live document.
        guard let document,connected,activeDrawer != .none,drawerTicket==ticket,
              drawerModeAtOpen==fieldMode,documentID==document else{return}
        endQuickPeriodChain()
        inputProxy.insertText(text)
    }
    private func openDrawer(_ mode: KeyboardDrawerMode) {
        let allowed=reconcileLanguageField()
        if (mode == .fix || mode == .translate) && !allowed {
            showToast("Use AI edits in a message first")
            return
        }
        dismissFloating()
        if activeDrawer == mode {
            closeDrawer()
            return
        }
        closeDrawer()
        resetEditing()
        activeDrawer = mode
        drawerModeAtOpen=fieldMode
        let ticket=drawerTicket
        rebuildToolbar()
        let opening = (mode == .fix || mode == .translate) ? cursor():nil
        let openingDocument=documentID
        let revision = contextRevision
        if mode == .clipboard {captureNewCopy()}
        let drawerView = KeyboardDrawerView(
            live:{[weak self] language in self?.startLive(language)},
            mode: mode, settings:{[weak self] in self?.openDrawer(.settings)}, selectTool:{ [weak self] in self?.runTool($0) },
            hasFullAccess: hasFullAccess && (mode != .fix && mode != .translate || safeProse),
            clipboard: clipboard,
            profile:profile,
            opening:opening,
            applyFix:{ [weak self] preview, remember in
                guard let self, self.contextRevision == revision, let opening, self.hasFullAccess, self.safeProse else { return false }
                return self.applyReviewedFix(preview,opening:opening,remember:remember)
            },
            testHaptic: { [weak self] in self?.canvasView.pulse() },
            applySettings: { [weak self] in self?.applyProfile() },
            readyToInsert: { [weak self] in
                guard let self,let opening,self.hasFullAccess,self.safeProse else {return false}
                return revision == self.contextRevision && opening == self.cursor()
            },
            translateService: translateService,
            onInsertText: { [weak self] text in
                self?.insertDrawerText(text,document:openingDocument,ticket:ticket)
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
        sampleExtensionMemory()
    }

    func applyReviewedFix(_ preview:GeminiFixPreview,opening:CursorStamp,remember:Bool) -> Bool {
        guard languageFieldAllowed,let text = FixExcerpt.replacement(preview,stamp:opening,live:cursor()),
              text != preview.original else { return false }
        resetEditing()
        let epoch=appearanceEpoch
        guard cursor() == opening else { return false }
        guard replaceSuffix(preview.original,with:text,at:opening) else {return false}
        if remember,safeProse,acknowledgedCursor(replacing(preview.original,with:text,at:opening),suffix:text,epoch:epoch) != nil {
            if let removed=profile.value.rememberFix(preview.original,preview.suggested) {
                syncRejection(removed)
            }
        }
        canvasView.pulse()
        return true
    }

    private func closeDrawer() {
        gemini.cancelInFlight()
        drawerTicket &+= 1
        drawerModeAtOpen=nil
        activeDrawer = .none
        if let host = drawerHost {
            drawerHost=nil
            host.willMove(toParent: nil)
            host.view.removeFromSuperview()
            host.removeFromParent()
            rebuildToolbar()
            sampleExtensionMemory()
        }
    }

    private func currentContextFingerprint() -> String {
        guard languageFieldAllowed else {return ""}
        let before = inputProxy.documentContextBeforeInput ?? ""
        let after = inputProxy.documentContextAfterInput ?? ""
        return "\(before.suffix(48))|\(after.prefix(16))"
    }

    private func previousWordBeforeCurrentToken() -> String {
        guard languageFieldAllowed,let context = inputProxy.documentContextBeforeInput else { return "" }
        let before = context.suffix(96)
        let trimmed = before.dropLast(currentToken.count).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
    }

    private var cachedToolPage: KeyboardPage?
    private var cachedSwitchRequirement:Bool?
    private var requiresOwnSwitchKey:Bool {
        #if DEBUG
        if let supplied=testNeedsInputModeSwitchKey {return supplied}
        #endif
        return needsInputModeSwitchKey
    }
    private var swipeStrip=false
    private var candidateButtons=[UIButton]()
    private struct EmojiOffer:Equatable {
        let glyph:String
        let phrase:String
        let stamp:CursorStamp
        let ticket:Int
        let epoch:UInt64
        let mode:CanvasFieldMode
    }
    private final class EmojiSuggestionButton:UIButton {
        var heldOffer:EmojiOffer?
        var activate:(()->Bool)?
        override func accessibilityActivate()->Bool {activate?() ?? false}
    }
    private let emojiWorker=ContextualEmojiWorker()
    private var emojiTask:Task<Void,Never>?
    private var emojiOffer:EmojiOffer?
    private weak var emojiSuggestionButton:EmojiSuggestionButton?
    private func clearEmojiOffer() {
        emojiTask?.cancel();emojiTask=nil
        emojiOffer=nil
        emojiSuggestionButton?.heldOffer=nil
        renderEmojiOffer()
    }
    private func renderEmojiOffer() {
        guard let b=emojiSuggestionButton else{return}
        let current=emojiOffer
        if let held=b.heldOffer,held != current {b.heldOffer=nil}
        let title=current?.glyph ?? ""
        if b.currentTitle != title {b.setTitle(title,for:.normal)}
        b.isEnabled=current != nil
        b.isAccessibilityElement=current != nil
        b.accessibilityLabel=current.map{"Insert emoji "+$0.glyph+" for "+$0.phrase}
        b.accessibilityHint=current==nil ? nil:"Appends the emoji; keeps your typed text"
        b.alpha=current==nil ? 0:1
    }
    // A queued literal may request a suggestion during the synchronous drain.
    // The main-actor task cannot publish until that drain yields, and the
    // existing ticket/stamp guards invalidate any request superseded by input.
    private var emojiRequestAvailable:Bool {
        connected && !editingHost && pendingGlide==nil && floating==nil && activeDrawer == .none && !showingSelection
    }
    private var emojiInputAvailable:Bool {
        emojiRequestAvailable && drainingInputDepth==0
    }
    private func requestEmojiOffer(_ expected:CursorStamp,mode:CanvasFieldMode,shellLiteral:Bool=false) {
        clearEmojiOffer()
        guard emojiRequestAvailable,mode.allowsLanguageActions,!requiresOwnSwitchKey,
              profile.value.options.suggestions,!manualOnly,!isSwipeResult,
              expected.id==feedbackDocument,stamp==expected,
              expected.after?.isEmpty != false || expected.after?.first?.isWhitespace==true else{return}
        let token=currentToken
        if !token.isEmpty {
            guard expected.permits(token),!shellLiteral,
                  !profile.value.pins.contains(token),!profile.hasRejection(token) else{return}
        }
        let ticket=generation,epoch=appearanceEpoch,before=String(expected.before.suffix(96))
        emojiTask=Task { [weak self,worker=self.emojiWorker] in
            let match=await worker.suggestion(before:before,version:UnicodeEmojiLibrary.supportedVersion)
            guard !Task.isCancelled,let self,self.emojiInputAvailable,self.generation==ticket,
                  self.appearanceEpoch==epoch,self.stamp==expected,self.priorFieldMode==mode,
                  self.feedbackDocument==expected.id,!self.requiresOwnSwitchKey,
                  self.profile.value.options.suggestions,let match else{return}
            self.emojiOffer=EmojiOffer(glyph:match.glyph,phrase:match.phrase,stamp:expected,ticket:ticket,epoch:epoch,mode:mode)
            self.renderEmojiOffer()
        }
    }
    @objc private func beginEmojiPress(_ sender:EmojiSuggestionButton) {
        sender.heldOffer=nil
        guard emojiInputAvailable,sender===emojiSuggestionButton,let offer=emojiOffer,
              sender.currentTitle==offer.glyph,offer.ticket==generation,offer.epoch==appearanceEpoch,offer.stamp==stamp else{return}
        sender.heldOffer=offer
    }
    @objc private func cancelEmojiPress(_ sender:EmojiSuggestionButton) {sender.heldOffer=nil}
    @objc private func endEmojiPress(_ sender:EmojiSuggestionButton) {
        guard let held=sender.heldOffer else{return}
        sender.heldOffer=nil
        _=insertEmojiOffer(held,from:sender)
    }
    @discardableResult private func insertEmojiOffer(_ offer:EmojiOffer,from sender:EmojiSuggestionButton)->Bool {
        guard emojiInputAvailable,sender===emojiSuggestionButton,sender.isDescendant(of:toolbarContainer),
              emojiOffer==offer,sender.currentTitle==offer.glyph,stamp==offer.stamp,
              generation==offer.ticket,appearanceEpoch==offer.epoch,
              reconcileLanguageField(),emojiInputAvailable else{return false}
        settleHostConfirmation(final:true)
        guard emojiInputAvailable,emojiOffer==offer,stamp==offer.stamp,
              generation==offer.ticket,appearanceEpoch==offer.epoch,fieldMode==offer.mode,
              cursor()==offer.stamp,inputProxy.selectedText?.isEmpty != false,
              documentID==offer.stamp.id,emojiInputAvailable,emojiOffer==offer,
              generation==offer.ticket,appearanceEpoch==offer.epoch else{return false}
        let value=(offer.stamp.before.last?.isWhitespace==true ? "":" ")+offer.glyph
        endQuickPeriodChain()
        clearEmojiOffer()
        guard emojiInputAvailable,generation==offer.ticket,appearanceEpoch==offer.epoch else{return false}
        sendingLiteral=true
        inputProxy.insertText(value)
        sendingLiteral=false
        if emojiInputAvailable,connected,generation==offer.ticket,appearanceEpoch==offer.epoch,
           documentID==offer.stamp.id,fieldMode==offer.mode,emojiInputAvailable,
           generation==offer.ticket,appearanceEpoch==offer.epoch {resetEditing()}
        return true
    }
    // The same three UIKit buttons deliberately survive ranking callbacks.
    // Their labels/tags may change while a finger is down. A physical tap
    // must select the semantic target seen at touch-down, never the label
    // occupying that reused slot when the finger finally lifts.
    private struct CandidateMeaning:Equatable {
        let word:String
        let suffix:String?
        let token:String
        let resting:Bool
        let swipe:Bool
        let restored:UndoRecord?
        let gapSeam:Bool
    }
    private struct CandidatePress {
        let scope:CanvasInputScope
        let generation:Int
        let stamp:CursorStamp?
        let meaning:CandidateMeaning
        let restingCursor:CursorStamp?
        let restingEmpty:Bool
    }
    private enum CandidatePressState {
        case idle, invalid, armed(CandidatePress)
    }
    private final class CandidateTouchButton:UIButton {
        var press:CandidatePressState = .idle
        var isRestingChoice=false
        override func accessibilityActivate()->Bool {
            // Accessibility selects the current spoken target directly.
            press = .idle
            return super.accessibilityActivate()
        }
    }
    private func candidateMeaning(_ button:UIButton)->CandidateMeaning? {
        guard button.isDescendant(of:toolbarContainer),button.isEnabled else {return nil}
        if (button as? CandidateTouchButton)?.isRestingChoice==true,
           suggestions.isEmpty,currentToken.isEmpty,!profile.value.options.showBar,
           let word=button.currentTitle,!word.isEmpty {
            return CandidateMeaning(word:word,suffix:nil,token:"",resting:true,swipe:false,restored:nil,gapSeam:false)
        }
        guard candidateButtons.contains(where:{$0 === button}),suggestions.indices.contains(button.tag) else {return nil}
        let item=suggestions[button.tag]
        guard button.currentTitle==item.word else {return nil}
        return CandidateMeaning(word:item.word,suffix:item.replacesSuffix,token:currentToken,
                                resting:false,swipe:isSwipeResult,restored:restoredChoice,gapSeam:item.isGapSeam)
    }
    @objc private func beginCandidatePress(_ sender:UIButton) {
        canvasView.pulse()
        guard let button=sender as? CandidateTouchButton else {return}
        button.press = .invalid
        guard let scope=captureCanvasScope(),scope.fieldMode.allowsLanguageActions,let document=scope.document,
              !editingHost,let meaning=candidateMeaning(button) else {return}
        var restingCursor:CursorStamp?
        var restingEmpty=false
        if meaning.resting {
            restingCursor=cursor()
            if restingCursor==nil {
                // The empty host can legitimately return nil context. A
                // non-empty field with unavailable text is not equivalent.
                restingEmpty = !inputProxy.hasText && inputProxy.selectedText?.isEmpty != false
                guard restingEmpty else {return}
            }
        } else {
            guard let stamp,stamp.id==document else {return}
        }
        button.press = .armed(CandidatePress(scope:scope,generation:generation,stamp:stamp,
                                             meaning:meaning,restingCursor:restingCursor,restingEmpty:restingEmpty))
    }
    @objc private func cancelCandidatePress(_ sender:UIButton) {
        // Keep a cancelled marker until a new touch-down/explicit accessibility
        // activation; a stray late release cannot become a programmatic tap.
        (sender as? CandidateTouchButton)?.press = .invalid
    }
    private func acceptsCandidateRelease(_ sender:UIButton)->Bool {
        guard let button=sender as? CandidateTouchButton else {return false}
        switch button.press {
        case .idle:return candidateMeaning(button) != nil // direct accessibility or test action
        case .invalid:return false
        case .armed(let held):
            // Consume a physical press exactly once, including rejected
            // releases. Only a new touch-down can arm another one.
            button.press = .invalid
            guard held.generation==generation,held.stamp==stamp,let current=candidateMeaning(button),
                  held.meaning==current,captureCanvasScope()==held.scope else {return false}
            if held.meaning.resting {
                if let expected=held.restingCursor {return cursor()==expected}
                return held.restingEmpty && cursor()==nil && !inputProxy.hasText &&
                    inputProxy.selectedText?.isEmpty != false
            }
            return true // the main explicit edit path checks the live CursorStamp.
        }
    }
    private struct CandidateStyle:Equatable {
        let theme:KeyboardTheme
        let size:Double
        let marked:Bool
        let highlighted:Bool
    }
    private var candidateStyles=[CandidateStyle?]()
    private func updateCandidates() {
        UIView.performWithoutAnimation { renderCandidates() }
    }
    private func renderCandidates() {
        guard candidateButtons.count == 3 else {return}
        let style=effectiveTheme
        let o=profile.value.options
        let correcting = !manualOnly && automatic?.autoApply==true && profile.value.correct && automaticCorrectionAllowed && !isSwipeResult && permitsCorrection(currentToken,autoInitial ? currentToken.lowercased() : currentToken)
        let literal=suggestions.firstIndex{$0.word==currentToken}
        let center=correcting || isSwipeResult || currentToken.isEmpty ? 0 : (literal==0 && suggestions.count>1 ? 1 : 0)
        let left=literal.flatMap{$0 != center ? $0 : nil} ?? (center==0 ? 1 : 0)
        let order=[left,center,3-left-center]
        if candidateStyles.count != candidateButtons.count {
            candidateStyles=Array(repeating:nil,count:candidateButtons.count)
        }
        for (slot,button) in candidateButtons.enumerated() {
            let index=order[slot]
            let item=suggestions.indices.contains(index) ? suggestions[index] : nil
            let word=item?.word ?? ""
            let marked=slot==1 && o.highlight && !word.isEmpty
            let highlighted=marked && correcting
            // A literal and its worker result arrive separately. Keep every
            // target/tag synchronous, but don't invalidate UIKit font/layout,
            // border and color state if the visual treatment is identical.
            let visual=CandidateStyle(theme:style,size:o.barSize,marked:marked,highlighted:highlighted)
            if candidateStyles[slot] != visual {
                let tint=style.isLight ? UIColor(red:0.02,green:0.28,blue:0.66,alpha:1) : UIColor(red:0.65,green:0.86,blue:1,alpha:1)
                button.titleLabel?.font = .systemFont(ofSize:CGFloat(o.barSize),weight:marked ? .semibold : .regular)
                button.backgroundColor=marked ? (highlighted ? tint : style.ink).withAlphaComponent(highlighted ? 0.14 : 0.07) : .clear
                button.layer.borderWidth=highlighted ? 0.55 : 0
                button.layer.borderColor=tint.withAlphaComponent(0.24).cgColor
                button.setTitleColor(highlighted ? tint : style.ink,for:.normal)
                candidateStyles[slot]=visual
                #if DEBUG
                testCandidateStyleUpdates+=1
                #endif
            }
            if button.tag != index {button.tag=index}
            if button.isEnabled != (item != nil) {button.isEnabled=item != nil}
            if button.title(for:.normal) != word {button.setTitle(word,for:.normal)}
            if button.accessibilityLabel != word {button.accessibilityLabel=word}
            let hint=item?.replacesSuffix != nil ? "Join the previous two parts" : highlighted ? "Space applies this correction" : (word==currentToken ? "Keep original spelling" : "Insert suggestion")
            if button.accessibilityHint != hint {button.accessibilityHint=hint}
        }
    }
    @objc private func hideKeyboardNow() { dismissKeyboard() }
    @objc private func recordFlightGlobeContact(_ sender:UIButton) {
        // Only our current required system control can report a breadcrumb.
        // The host can change to a sensitive field before delivering a
        // selection callback. Verify transient traits/identity on this
        // occasional globe contact, never read text or persist the scope.
        guard flight.enabled,flightScopeAllowed,requiresOwnSwitchKey,
              sender.accessibilityIdentifier=="synapse.input-mode-switch",
              sender.isDescendant(of:toolbarContainer),
              let scope=captureCanvasScope(seedFeedback:false),scope.fieldMode.allowsLanguageActions,
              flightAllows(scope) else{return}
        // This is a touch-down breadcrumb, not evidence of an OS mode switch.
        flight.event(.switchRequest,allowed:true)
    }
    private func rebuildToolbar() {
        guard readyForChanges, !updatingToolbar, floating==nil, resizeBar==nil else {return}
        updatingToolbar=true
        defer {updatingToolbar=false}
        let allowed=languageFieldAllowed
        showingSelection=allowed && activeDrawer == .none && inputProxy.selectedText?.isEmpty == false
        let o=profile.value.options
        let resting=o.quiet != true && suggestions.isEmpty && !o.showBar && currentToken.isEmpty
        let pad=canvasView.page == .numpad && activeDrawer == .none
        // Never expose an empty strip or stale tap target during a refresh.
        if suggestions.isEmpty && !currentToken.isEmpty && o.suggestions && !pad &&
            !showingSelection && allowed &&
            activeDrawer == .none && stamp != nil {
            suggestions=[SuggestionItem(word:currentToken,score:0,autoApply:false)]
        }
        let typing = !pad && !showingSelection && o.suggestions && allowed &&
            (!suggestions.isEmpty || resting) && activeDrawer == .none
        // Repeated host notifications and non-letter keys should not tear
        // down the idle stack while a second finger is already touching it.
        let idle = !typing && !showingSelection && activeDrawer == .none
        let requiresSwitch=requiresOwnSwitchKey
        let switchChanged=cachedSwitchRequirement != requiresSwitch
        if !switchChanged && idle && cachedToolPage == canvasView.page && !toolbarContainer.subviews.isEmpty { return }
        cachedToolPage = idle ? canvasView.page : nil
        if !switchChanged && typing && !resting && swipeStrip==isSwipeResult && candidateButtons.count==3 {
            updateCandidates()
            return
        }
        cachedSwitchRequirement=requiresSwitch
        swipeStrip=isSwipeResult
        candidateButtons.removeAll()
        emojiSuggestionButton=nil
        candidateStyles.removeAll()
        toolbarContainer.subviews.forEach { $0.removeFromSuperview() }
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fill
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        let style = effectiveTheme
        let glass = style.isGlass && !UIAccessibility.isReduceTransparencyEnabled && !UIAccessibility.isDarkerSystemColorsEnabled
        let amount = glass ? CGFloat(canvasView.glassStrength) : 0
        stack.layer.cornerCurve = .continuous
        stack.layer.cornerRadius = min(20,max(11,(activePreset.baseHeightPt+fineHeightOffset)*0.066))
        stack.backgroundColor = UIColor.white.withAlphaComponent(amount * (style.isLight ? 0.52 : 0.13))
        stack.layer.borderColor = UIColor.white.withAlphaComponent(amount*(style.isLight ? 0.92 : 0.28)).cgColor
        stack.layer.borderWidth = amount > 0 ? 0.65 : 0
        if canvasView.usesSystemGlass {
            stack.layer.borderWidth=0
            stack.backgroundColor = .clear
        }
        toolbarContainer.addSubview(stack)
        let hide=UIButton(type:.system)
        hide.translatesAutoresizingMaskIntoConstraints=false
        hide.setImage(UIImage(systemName:"chevron.down"),for:.normal)
        hide.tintColor=style.ink
        hide.accessibilityLabel="Hide keyboard"
        hide.accessibilityIdentifier="synapse.dismiss"
        hide.addTarget(self,action:#selector(hideKeyboardNow),for:.touchUpInside)
        toolbarContainer.addSubview(hide)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: toolbarContainer.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: toolbarContainer.bottomAnchor, constant: -4),
            stack.leadingAnchor.constraint(equalTo: toolbarContainer.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo:hide.leadingAnchor),
            hide.widthAnchor.constraint(equalToConstant:34),
            hide.trailingAnchor.constraint(equalTo:toolbarContainer.trailingAnchor),
            hide.topAnchor.constraint(equalTo:toolbarContainer.topAnchor),
            hide.bottomAnchor.constraint(equalTo:toolbarContainer.bottomAnchor),
        ])

        func icon(_ symbol:String,_ action:Selector,_ name:String,_ width:CGFloat) {
            let button = UIButton(type:.system)
            button.setImage(UIImage(systemName:symbol) ?? UIImage(systemName:"character.book.closed"),for:.normal)
            button.tintColor = symbol=="sparkles" && glass ? (style.isLight ? UIColor.systemIndigo : UIColor.systemTeal) : effectiveTheme.ink
            button.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize:17,weight:.regular),forImageIn:.normal)
            button.accessibilityLabel = name
            button.addTarget(self,action:#selector(feelControl),for:.touchDown)
            button.addTarget(self,action:action,for:.touchUpInside)
            stack.addArrangedSubview(button)
            button.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:width).isActive = true
        }
        func menu() { icon("square.grid.2x2.fill",#selector(openMenu),"Tools",typing ? 0.092 : 0.16) }
        if showingSelection {
            for (index,title) in ["Enhance","Professional","Geeky 🤓"].enumerated(){
                let button=UIButton(type:.system)
                button.tag=index
                button.setTitle(title,for:.normal)
                button.accessibilityHint="Rewrite selected text with Gemini"
                button.titleLabel?.font = .systemFont(ofSize:15,weight:.semibold)
                button.titleLabel?.adjustsFontSizeToFitWidth=true
                button.setTitleColor(index==0 ? .white : style.ink,for:.normal)
                if index==0 {button.backgroundColor = .systemIndigo}
                button.layer.cornerRadius=stack.layer.cornerRadius
                button.addTarget(self,action:#selector(rewrite(_:)),for:.touchUpInside)
                stack.addArrangedSubview(button)
                button.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:index==1 ? 0.34 : 0.255).isActive=true
            }
            icon("doc.on.clipboard",#selector(openClipboardDrawer),"Clipboard",0.075)
        } else {
        if o.leftMenu { menu() }
        if typing {
            icon("doc.on.clipboard",#selector(openClipboardDrawer),"Clipboard",0.092)
            if isSwipeResult { icon("sparkles",#selector(reviewSwipe),"Ask Gemini about this swipe",0.092) }
            else if o.alwaysAI { icon("sparkles",#selector(openFix),"AI edits",0.092) }
            for i in 0..<3 {
                // System title fades continually restart at normal typing speed.
                let button = CandidateTouchButton(type:resting ? .system : .custom)
                button.isRestingChoice=resting
                button.tag = i
                button.addTarget(self,action:#selector(beginCandidatePress(_:)),for:.touchDown)
                button.addTarget(self,action:#selector(cancelCandidatePress(_:)),for:[.touchUpOutside,.touchCancel])
                button.layer.cornerRadius=stack.layer.cornerRadius
                button.layer.cornerCurve = .continuous
                if resting {
                    button.titleLabel?.font = .systemFont(ofSize:CGFloat(o.barSize))
                    button.setTitle(["I","the","and"][i],for:.normal)
                } else {candidateButtons.append(button)}
                button.titleLabel?.adjustsFontSizeToFitWidth = true
                button.titleLabel?.minimumScaleFactor = 0.7
                button.setTitleColor(effectiveTheme.ink,for:.normal)
                button.addTarget(self,action:#selector(didTapSuggestion(_:)),for:.touchUpInside)
                stack.addArrangedSubview(button)
                button.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:((o.alwaysAI || isSwipeResult) ? 0.21 : 0.24)+(i==1 ? 0.032 : -0.016)).isActive = true
            }
        } else {
            if pad {
                icon("function",#selector(openMath),"Calculator",0.17)
                icon("doc.on.clipboard",#selector(openClipboardDrawer),"Clipboard",0.17)
            } else if o.quiet != true {
            for (i,tool) in o.tools.enumerated() {
                icon(tool.symbol,#selector(chooseTool(_:)),tool.rawValue,0.17)
                stack.arrangedSubviews.last?.tag=i
            }
            } else {
                let spacer=UIView()
                stack.addArrangedSubview(spacer)
                spacer.widthAnchor.constraint(equalTo:stack.widthAnchor,multiplier:0.50).isActive=true
            }
            icon("gearshape.fill",#selector(toggleGlassEffect),"Keyboard settings",0.18)
        }
        if !o.leftMenu { menu() }
        }
        // Preserve the old flexible residual width without turning the
        // entire residual region into a keyboard-switch target.
        let remainder=UIView()
        remainder.isUserInteractionEnabled=requiresSwitch || (typing && !resting && !isSwipeResult)
        remainder.isAccessibilityElement=false
        remainder.setContentHuggingPriority(.defaultLow,for:.horizontal)
        stack.addArrangedSubview(remainder)
        if requiresSwitch {
            let globe = UIButton(type:.system)
            globe.translatesAutoresizingMaskIntoConstraints=false
            globe.setImage(UIImage(systemName:"globe"),for:.normal)
            globe.tintColor = effectiveTheme.ink
            globe.accessibilityLabel = "Switch keyboard for system dictation"
            globe.accessibilityIdentifier = "synapse.input-mode-switch"
            globe.isExclusiveTouch = true
            globe.isMultipleTouchEnabled = false
            // Apple's documented all-events action supports intentional
            // tap and hold/upward system picker. Do not bypass host policy.
            globe.addTarget(self,action:#selector(recordFlightGlobeContact(_:)),for:.touchDown)
            globe.addTarget(self,action:#selector(handleInputModeList(from:with:)),for:.allTouchEvents)
            remainder.addSubview(globe)
            let preferred=globe.widthAnchor.constraint(equalTo:remainder.widthAnchor)
            preferred.priority = .defaultHigh
            NSLayoutConstraint.activate([
                globe.trailingAnchor.constraint(equalTo:remainder.trailingAnchor),
                globe.topAnchor.constraint(equalTo:remainder.topAnchor),
                globe.bottomAnchor.constraint(equalTo:remainder.bottomAnchor),
                globe.widthAnchor.constraint(lessThanOrEqualToConstant:44),
                preferred
            ])
        } else if typing && !resting && !isSwipeResult {
            // Face ID system globe below keyboard makes the residual width
            // available to one explicit emoji. Existing word widths unchanged.
            let button=EmojiSuggestionButton(type:.custom)
            button.translatesAutoresizingMaskIntoConstraints=false
            button.titleLabel?.font = .systemFont(ofSize:CGFloat(o.barSize)+3)
            button.titleLabel?.adjustsFontSizeToFitWidth=true
            button.titleLabel?.minimumScaleFactor=0.6
            button.accessibilityIdentifier="synapse.emoji-suggestion"
            button.addTarget(self,action:#selector(beginEmojiPress(_:)),for:.touchDown)
            button.addTarget(self,action:#selector(endEmojiPress(_:)),for:.touchUpInside)
            button.addTarget(self,action:#selector(cancelEmojiPress(_:)),for:[.touchCancel,.touchUpOutside])
            button.activate={ [weak self,weak button] in
                guard let self,let button,let offer=self.emojiOffer else{return false}
                button.heldOffer=nil
                return self.insertEmojiOffer(offer,from:button)
            }
            remainder.addSubview(button)
            let preferred=button.widthAnchor.constraint(equalTo:remainder.widthAnchor)
            preferred.priority = .defaultHigh
            NSLayoutConstraint.activate([
                button.trailingAnchor.constraint(equalTo:remainder.trailingAnchor),
                button.topAnchor.constraint(equalTo:remainder.topAnchor),
                button.bottomAnchor.constraint(equalTo:remainder.bottomAnchor),
                button.widthAnchor.constraint(lessThanOrEqualToConstant:44),preferred
            ])
            emojiSuggestionButton=button
            renderEmojiOffer()
        }
        if !candidateButtons.isEmpty {updateCandidates()}
    }

    // MARK: - KeyboardCanvasDelegate
    @objc private func openMath(){
        guard fieldMode != .sensitive,floating==nil,let snap=cursor() else {showToast("Place the cursor first");return}
        let revision=contextRevision
        mount(PocketPad(insert:{[weak self] text in
            guard let self else {return}
            self.dismissFloating()
            guard self.fieldMode != .sensitive,self.contextRevision==revision,self.cursor()==snap else {self.showToast("Cursor moved");return}
            self.inputProxy.insertText(text)
        },close:{[weak self] in self?.dismissFloating()}),inside:view)
    }

    private var deletionStart:CursorStamp?
    private var deletionMode:CanvasFieldMode?
    private var deletionRevision=0
    public func canvasDeleteDrag(_ count:Int,commit:Bool) {
        if commit {settleHostConfirmation(final:true)}
        if count<0 && !commit {
            reconcileLanguageField()
            guard fieldMode != .sensitive else {deletionStart=nil;return}
            deletionStart=cursor()
            deletionMode=fieldMode
            deletionRevision=contextRevision
            return
        }
        defer {if commit {deletionStart=nil;deletionMode=nil;toastLabel.alpha=0}}
        guard fieldMode != .sensitive,deletionMode==fieldMode,let start=deletionStart, deletionRevision==contextRevision,
              start==cursor(),draft==nil,floating==nil else {return}
        let removed=WordDrag.suffix(start.before,count:count)
        if !commit {
            toastLabel.layer.removeAllAnimations()
            toastLabel.text=removed.isEmpty ? "Keep text" : "Delete • " + String(removed.suffix(28))
            toastLabel.alpha=1
        } else if !removed.isEmpty {
            endQuickPeriodChain()
            resetEditing()
            _=replaceSuffix(removed,with:"",at:start,manualDeletion:true)
        }
    }

    private var preferredColumn:Int?
    public func canvasCursorBegan() {
        settleHostConfirmation(final:true)
        endQuickPeriodChain()
        preferredColumn=nil
        resetEditing()
    }

    // The proxy exposes local text but no host line rectangles. Estimate
    // word wrapping at body size, keeping offsets in whole Characters.
    public func canvasCursorMoved(columns:Int,lines:Int) {
        guard draft==nil else {return}
        var offset=columns
        if lines == 0 || fieldMode == .sensitive { preferredColumn=nil }
        else {
            let left=Array((inputProxy.documentContextBeforeInput ?? "").suffix(768))
            let right=Array((inputProxy.documentContextAfterInput ?? "").prefix(768))
            let text=left+right
            let font=UIFont.preferredFont(forTextStyle:.body)
            let width=max(120,view.bounds.width-48)
            let capacity=max(8,Int(width/(font.pointSize*0.5)))
            var rows=[Range<Int>]()
            var start=0
            while start < text.count {
                var end=start, split=start, units=0
                while end<text.count && !text[end].isNewline {
                    let cost=text[end].isASCII ? 1 : 2
                    if units+cost>capacity {break}
                    units+=cost
                    end+=1
                    if text[end-1].isWhitespace {split=end}
                }
                if end<text.count && text[end].isNewline {
                    rows.append(start..<end)
                    start=end+1
                } else {
                    if end<text.count && split>start {end=split}
                    rows.append(start..<end)
                    start=end
                }
            }
            if text.isEmpty || text.last?.isNewline == true {rows.append(start..<start)}
            let row=rows.lastIndex(where:{$0.lowerBound<=left.count}) ?? 0
            let target=max(0,min(rows.count-1,row+lines))
            if row != target {
                let desired=max(0,(preferredColumn ?? (left.count-rows[row].lowerBound))+columns)
                preferredColumn=desired
                let dest=rows[target]
                let wrapped=dest.upperBound<text.count && !text[dest.upperBound].isNewline
                let last=max(0,dest.count-(wrapped ? 1 : 0))
                offset=dest.lowerBound+min(desired,last)-left.count
            } else if columns != 0 {preferredColumn=nil}
        }
        if offset != 0 { inputProxy.adjustTextPosition(byCharacterOffset:offset) }
    }

    // Some proxies acknowledge the last letter only after an explicit
    // boundary. Insert that exact separator immediately and permit one
    // bounded acknowledgement. Dot is intentionally excluded: it can begin
    // a domain or filename, and its existing deferred-space gate is separate.
    private static func echoBoundary(_ separator:String)->Bool {
        switch separator {
        case " ",",","!","?",";":return true
        default:return false
        }
    }
    private func boundaryDuringEcho(separator:String)->Bool {
        guard Self.echoBoundary(separator),languageFieldAllowed,let expected=stamp, let previous=pendingEcho,
              expected != previous, cursor()==previous, expected.permits(currentToken),
              let replacement=correction(for:currentToken,previous:previousWordBeforeCurrentToken()) else {return false}
        let typed=currentToken
        let terminated=expected.appending(separator)
        let suffix=typed+separator
        let epoch=appearanceEpoch
        resetEditing()
        let ticket=generation
        inputProxy.insertText(separator)
        func finish(_ controller:KeyboardViewController)->Bool {
            guard controller.generation==ticket,controller.appearanceEpoch==epoch,
                  controller.profile.value.correct,controller.automaticCorrectionAllowed,controller.activeDrawer == .none,
                  controller.floating==nil,controller.pendingEcho==nil,
                  let live=controller.acknowledgedCursor(terminated,suffix:suffix,epoch:epoch) else {return false}
            let intended=controller.replacing(suffix,with:replacement+separator,at:live)
            controller.resetEditing()
            guard controller.replaceSuffix(suffix,with:replacement+separator,at:live,automaticEdit:true) else {return true}
            controller.undoStamp=controller.verifiedResult(intended,suffix:replacement+separator)
            controller.lastAutoUndo=UndoRecord(originalTyped:typed,appliedWord:replacement,trailingSeparator:separator,contextFingerprint:controller.currentContextFingerprint())
            controller.count{$0.words+=1;$0.corrections+=1;$0.taps+=1}
            if separator==" " {controller.predictNext(replacement)}
            return true
        }
        // If the separator already made the exact text visible, commit before the
        // next fast tap can invalidate this revision. A shortened rolling
        // window is accepted only with the existing complete-suffix check.
        if !finish(self) {
            DispatchQueue.main.async { [weak self] in
                guard let self else {return}
                _=finish(self)
            }
        }
        return true
    }
    public func canvasDidTapKey(_ key: KeySpec) {
        guard readyForChanges,connected,!editingHost else {return}
        // A fresh tap normally checks traits once in applyKey. Only the
        // pending-swipe barrier needs to invalidate before enqueueing.
        if pendingGlide != nil {reconcileLanguageField()}
        let point=canvasView.contact, tap=canvasView.lastTap, gapSeam=canvasView.gapSeamContact
        let queuedAt=pendingGlide != nil && (profile.value.options.diagnostics || flight.enabled) ? CACurrentMediaTime():nil
        // Capture at physical touch-down, not when an ordered release or
        // a delayed swipe finally drains. Accessibility/direct actions
        // still use their actual dispatch time. Long contacts are not taps.
        var spaceTapAt:CFTimeInterval?=nil
        if key.id=="space" {
            if let timing=canvasView.spaceContact {
                if timing.startedAt.isFinite,timing.startedAt>=0,
                   timing.durationMs.map({$0.isFinite && $0>=0 && $0<450}) != false {
                    spaceTapAt=timing.startedAt
                }
            } else {spaceTapAt=CACurrentMediaTime()}
        }
        if enqueue(.tap(key,point,tap,queuedAt,spaceTapAt,gapSeam)) {return}
        applyKey(key,contact:point,tap:tap,spaceTapAt:spaceTapAt,gapSeam:gapSeam)
    }
    private func applyKey(_ key:KeySpec,contact:CGPoint?,tap:TapPoint?,spaceTapAt:CFTimeInterval?,gapSeam:Bool) {
        // A new action first acknowledges any exact completed undo, or
        // cancels it if its text is still unverified.
        let allowed=reconcileLanguageField()
        let actionMode=priorFieldMode ?? fieldMode
        settleHostConfirmation(final:true)
        if key.id != "space" {endQuickPeriodChain()}
        let spaceScope=key.id=="space" && profile.value.options.period && allowed ? quickPeriodScope():nil
        if let scope=spaceScope,let blockedQuickPeriod,blockedQuickPeriod != scope {
            endQuickPeriodChain()
        }
        let measure=allowed && profile.value.options.diagnostics && key.kind=="char" && key.label.first?.isLetter==true
        let measureFlight=allowed && flight.enabled && flightScopeAllowed && key.kind=="char" && key.label.first?.isLetter==true
        let began=(measure || measureFlight) ? CACurrentMediaTime():nil
        if resizeBar != nil {return}
        if let draft {liveKey(key,draft);return}
        if restoredChoice != nil {resetEditing()}
        // Changing pages to reach punctuation is not a word boundary.
        // Keep a pending echo until the symbol itself is tapped.
        if ["mode_symbols","mode_letters","mode_symbols2"].contains(key.id),
           let expected=stamp, awaitingEcho(cursor(),expected:expected) {
            canvasView.page = key.id=="mode_letters" ? .letters : (key.id=="mode_symbols" ? .symbols : .symbols2)
            rebuildToolbar()
            return
        }
        if pendingEcho != nil {
            let echoSeparator=key.id=="space" ? " " : key.label
            if boundaryDuringEcho(separator:echoSeparator) {
                if echoSeparator==" " {blockQuickPeriod(spaceScope)}
                return
            }
        }
        var outstanding: CursorStamp?
        var verifiedLiteralContext:CursorStamp?
        if let expected=stamp {
            let actual=cursor()
            if actual==expected, !currentToken.isEmpty, !isSwipeResult,
               pendingPeriod==nil, key.kind=="char", key.label.first?.isLetter==true {
                // Already verified the same uninterrupted in-word cursor.
                // There is no host edit before the literal insert below.
                // Reuse only the exact match; delayed echoes and boundaries
                // keep their fresh reads and existing guards.
                verifiedLiteralContext=actual
            }
            if expected != actual {
                if isSwipeResult,Self.matchesCommit(actual,expected,suffix:swipeInsertion) {
                    stamp=actual
                } else if key.kind=="char", key.label.first?.isLetter==true, awaitingEcho(actual,expected:expected) {
                    outstanding=expected
                } else if !reanchor(actual,from:expected) { resetEditing() }
            }
        }
        if let period=pendingPeriod {
            pendingPeriod=nil
            if key.id=="space",automaticCorrectionAllowed,profile.value.correct,cursor()==period.stamp,
               period.stamp.before.hasSuffix(period.typed+".") {
                blockQuickPeriod(spaceScope)
                let prefix=String(period.stamp.before.dropLast(period.typed.count+1))
                resetEditing()
                guard replaceSuffix(period.typed+".",with:period.replacement+". ",at:period.stamp,automaticEdit:true) else {return}
                undoStamp=CursorStamp(id:period.stamp.id,before:prefix,after:period.stamp.after).appending(period.replacement+". ")
                lastAutoUndo=UndoRecord(originalTyped:period.typed,appliedWord:period.replacement,trailingSeparator:". ",contextFingerprint:currentContextFingerprint())
                count { $0.corrections+=1; $0.words+=1; $0.taps+=1 }
                return
            }
        }
        count { $0.taps+=1 }
        if key.id != "backspace" { lastAutoUndo = nil; undoStamp = nil }
        if isSwipeResult && key.id != "backspace" {
            if key.id.hasPrefix("char_") {
                // A host can move to a new field synchronously when the
                // implicit inter-word gap is inserted. Never send the
                // following literal into that new field.
                let epoch=appearanceEpoch
                guard let opening=cursor(),opening==stamp else {interruptInput();resetEditing();return}
                let gap=opening.appending(" ")
                inputProxy.insertText(" ")
                guard connected,appearanceEpoch==epoch,documentID==opening.id,languageFieldAllowed else {
                    interruptInput()
                    resetEditing()
                    return
                }
                let visible=cursor()
                if Self.matchesCommit(visible,gap,suffix:" ") {
                    verifiedLiteralContext=visible
                } else if visible==opening {
                    // Known older echo: preserve the logical gap as part of
                    // the new token's cursor, without authorizing deletion.
                    outstanding=gap
                    verifiedLiteralContext=visible
                } else {interruptInput();resetEditing();return}
            }
            resetEditing()
        }
        guard fieldMode==actionMode else {interruptInput();reconcileLanguageField();return}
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
            deletionStart=nil
            handleBackspace()
            return
        case "mode_symbols":
            closeDrawer()
            canvasView.page = .symbols
            candidateButtons.removeAll()
            rebuildToolbar()
            return
        case "mode_symbols2":
            closeDrawer()
            canvasView.page = .symbols2
            candidateButtons.removeAll()
            rebuildToolbar()
            return
        case "mode_letters":
            closeDrawer()
            canvasView.page = .letters
            candidateButtons.removeAll()
            rebuildToolbar()
            return
        case "mode_numpad":
            closeDrawer()
            canvasView.page = .numpad
            candidateButtons.removeAll()
            rebuildToolbar()
            return
        case "mode_emoji":
            if profile.value.options.quickEmoji,let recent=UserDefaults.standard.stringArray(forKey:"recentEmoji")?.first {
                inputProxy.insertText(recent); resetEditing()
            } else { openDrawer(.emojiAndGif) }
            return
        case "return_action":
            commitBoundary(separator: "\n")
            return
        case "space":
            let blocked=spaceScope != nil && blockedQuickPeriod==spaceScope
            if !blocked,spaceScope != nil,let now=spaceTapAt,now>=spaceTime,now-spaceTime<0.45,
               let last=spaceStamp,last==cursor(),
               last.before.hasSuffix(" "),last.before.dropLast().last?.isLetter == true,
               !quickPeriodLiteralContext(last) {
                _=replaceSuffix(" ",with:". ",at:last)
                resetEditing()
                blockQuickPeriod(spaceScope)
                return
            }
            // Once any space in this streak is unconfirmed, a one-edit-late
            // echo cannot be distinguished from an acknowledgement of the
            // current space. Preserve all further literal spaces.
            let acknowledged=commitBoundary(separator: " ",armQuickPeriod:spaceScope != nil && !blocked)
            if !blocked,let spaceScope,spaceScope==quickPeriodScope(),let acknowledged {
                if let time=spaceTapAt {
                    spaceTime=time
                    spaceStamp=acknowledged
                } else {spaceStamp=nil}
            } else {blockQuickPeriod(spaceScope)}
            return
        default:
            break
        }

        let wantsCap=key.kind=="char" && profile.value.options.capitalize && canvasView.shiftState==0 &&
            currentToken.isEmpty && allowed && inputProxy.autocapitalizationType != UITextAutocapitalizationType.none
        // Capitalization needs the context only at the start of a token.
        let before=wantsCap ? (inputProxy.documentContextBeforeInput ?? "") : ""
        let cap=wantsCap && (before.isEmpty || before.hasSuffix("\n") || [". ","! ","? "].contains(where:before.hasSuffix))
        let ch = (key.kind == "char" && (canvasView.shiftState > 0 || cap)) ? key.label.uppercased() : key.label
        // Literal fields do not need a cursor snapshot, contacts or a
        // language token. Preserve only an explicit Shift state.
        guard fieldMode==actionMode else {interruptInput();reconcileLanguageField();return}
        if !allowed {
            let literal=key.kind=="char" && canvasView.shiftState>0 ? key.label.uppercased():key.label
            inputProxy.insertText(literal)
            if key.kind=="char",canvasView.shiftState==1 {canvasView.shiftState=0}
            reconcileLanguageField()
            return
        }
        // A dot can start a domain. Delay correction until a following space.
        if ch==".",let expected=stamp,expected==cursor(),expected.permits(currentToken),
           let replacement=correction(for:currentToken,previous:previousWordBeforeCurrentToken()),cursor()==expected {
            let typed=currentToken
            inputProxy.insertText(".")
            resetEditing()
            pendingPeriod=(expected.appending("."),typed,replacement)
            return
        }
        if [",","!","?",";"].contains(ch) { commitBoundary(separator:ch); return }
        let acknowledged = verifiedLiteralContext ?? cursor()
        var prior = outstanding ?? acknowledged
        if prior == nil, currentToken.isEmpty, inputProxy.selectedText?.isEmpty != false,
           inputProxy.documentContextBeforeInput == nil, let id=documentID {
            // Empty fields can return nil until their first edit is reflected.
            prior = CursorStamp(id:id,before:"",after:String((inputProxy.documentContextAfterInput ?? "").prefix(32)))
        }
        guard fieldMode==actionMode else {interruptInput();reconcileLanguageField();return}
        let insertingAt=began.map { _ in CACurrentMediaTime() }
        sendingLiteral = true
        inputProxy.insertText(ch)
        sendingLiteral = false
        let returnedAt=began.map{_ in CACurrentMediaTime()}
        if measure,let began,let insertingAt,let returnedAt {
            metrics.recordLatency(.beforeInsert,ms:(insertingAt-began)*1000)
            metrics.recordLatency(.proxyInsert,ms:(returnedAt-insertingAt)*1000)
        }
        lastAutoUndo = nil
        undoStamp = nil
        let afterMode=fieldMode
        let allowedAfter=afterMode.allowsLanguageActions
        guard allowed && allowedAfter else {
            if key.kind=="char",canvasView.shiftState==1 {canvasView.shiftState=0}
            if allowed != allowedAfter {reconcileLanguageField()}
            return
        }
        // Reuse the existing post-insertion field check; no extra proxy reads
        // on the latency path solely for the non-text recorder.
        if measureFlight,afterMode==actionMode,prior?.id==feedbackDocument,
           let began,let insertingAt,let returnedAt {
            flight.record(stage:.beforeInsert,ms:(insertingAt-began)*1000,allowed:flightScopeAllowed)
            flight.record(stage:.proxyInsert,ms:(returnedAt-insertingAt)*1000,allowed:flightScopeAllowed)
        }
        if key.kind == "char" && ch.first?.isLetter == true {
            if currentToken.isEmpty { clearContactTrace() }
            if let point=contact, contacts.count==currentToken.count, contacts.count<28 {
                if gapSeam {gapSeamMask |= UInt32(1)<<contacts.count}
                contacts.append(point)
            } else { clearContactTrace() }
            if let point=tap, taps.count<40 { taps.append(point) }
            if currentToken.isEmpty { autoInitial=cap }
            currentToken.append(ch)
            // If an earlier host callback interrupted the token, recover the
            // complete visible word for manual selection only.
            if currentToken == ch, let prior, prior.before.last?.isLetter == true {
                let prefix=String(prior.before.reversed().prefix(while:{$0.isLetter}).reversed())
                if prefix.count<28,prior.before.count>prefix.count,prior.permits(prefix),Profile.allowed(prefix+ch) {
                    currentToken=prefix+ch
                    manualOnly=true
                    autoInitial=false
                    clearContactTrace()
                    taps.removeAll()
                }
            }
            if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
            // UIKit can still return pre-insertion text on this turn. Track the
            // intended suffix, then require an exact live match before deleting.
            let observed = cursor()
            let expected = prior?.appending(ch) ?? observed
            if measure,let expected,prior != nil {metrics.recordEchoMatch(observed==expected)}
            if measureFlight,let expected,let observed,prior?.id==feedbackDocument,observed.id==feedbackDocument,afterMode==actionMode,connected {
                flight.event(observed==expected ? .echoMatch:.echoMismatch,allowed:flightScopeAllowed)
            }
            let behind = outstanding != nil && observed == acknowledged
            pendingEcho = behind ? acknowledged : ((observed == nil || observed == prior) ? prior : nil)
            if let prior, observed != nil, observed != prior, observed != expected, !behind {
                if !reanchor(observed,from:expected,inserting:true) {interruptInput();resetEditing()}
                return
            }
            refreshSuggestionsAsync(expected:expected)
        } else { resetEditing() }
    }

    public func canvasDidLongPressKey(_ key: KeySpec, accent: String) {
        guard readyForChanges,connected,!editingHost else {return}
        reconcileLanguageField()
        if enqueue(.accent(key,accent)) {return}
        endQuickPeriodChain()
        settleHostConfirmation(final:true)
        if let draft {draft.edit(draft.input+accent);return}
        if key.id=="mode_emoji" { openDrawer(.emojiAndGif); return }
        if [",","!","?",";"].contains(accent) {
            if pendingEcho != nil,boundaryDuringEcho(separator:accent) {return}
            commitBoundary(separator:accent)
            return
        }
        inputProxy.insertText(canvasView.shiftState > 0 ? accent.uppercased() : accent)
        if canvasView.shiftState == 1 { canvasView.shiftState = 0 }
        resetEditing()
    }
    public func canvasDidRequestRepeatBackspace() {
        guard readyForChanges,connected,!editingHost else {return}
        reconcileLanguageField()
        if enqueue(.repeatDelete) {return}
        endQuickPeriodChain()
        settleHostConfirmation(final:true)
        deletionStart=nil
        if let draft {draft.edit(String(draft.input.dropLast()));return}
        handleBackspace()
    }

    @objc private func reviewSwipe() {
        let token=currentToken
        let revision=contextRevision, mode=fieldMode
        guard mode.allowsLanguageActions,isSwipeResult, let opening=stamp, opening==cursor(), opening.permits(token),
              inputProxy.selectedText?.isEmpty != false, floating==nil else {
            showToast("Swipe again to review"); return
        }
        let sample=suggestions.map { $0.word }.filter(Profile.allowed).joined(separator:" • ")
        guard !sample.isEmpty else {showToast("No spelling to review");return}
        let valid:()->Bool = { [weak self] in
            guard let self, self.hasFullAccess, self.safeProse, self.floating != nil else {return false}
            return self.contextRevision==revision && self.cursor()==opening && self.fieldMode==mode &&
                self.inputProxy.selectedText?.isEmpty != false && self.currentToken==token && self.isSwipeResult
        }
        let panel=RewritePreview(sample:sample,tone:"Swipe repair",access:hasFullAccess,
            valid:valid,apply:{ [weak self] word in
                guard let self,valid(),Profile.allowed(word) else {return}
                let prev=self.previousWordBeforeCurrentToken()
                let epoch=self.appearanceEpoch
                if token != word {
                    guard self.replaceSuffix(token,with:word,at:opening) else {return}
                }
                if self.acknowledgedCursor(self.replacing(token,with:word,at:opening),suffix:word,epoch:epoch) != nil {
                    self.learn(word,prev:prev,explicit:true)
                }
                self.dismissFloating()
            },setup:{[weak self] in self?.dismissFloating();self?.openDrawer(.fix)},
            close:{[weak self] in self?.dismissFloating()})
        mount(panel,inside:view)
    }

    public func canvasDidCommitSwipe(points:[CGPoint],durationMs:Double) {
        canvasDidCommitSwipe(points:points,durationMs:durationMs,times:[],aspect:0)
    }
    public func canvasDidCommitSwipe(points:[CGPoint],durationMs:Double,times:[Double],aspect:Float) {
        guard readyForChanges,connected,!editingHost,profile.value.swipe else { return }
        guard reconcileLanguageField(),floating==nil,inputProxy.selectedText?.isEmpty != false else{return}
        if enqueue(.glide(points,durationMs,times,aspect)) {return}
        endQuickPeriodChain()
        settleHostConfirmation(final:true)
        let requestMode=fieldMode
        let start = cursor()
        guard fieldMode==requestMode else {return}
        // The previous swipe is already in the proxy, even without trailing space.
        let words = (start?.before ?? "").lowercased().split(whereSeparator:{ !$0.isLetter }).suffix(2)
        let prev = words.joined(separator:" ")
        let learned = canLearn ? profile.value.next(words.last.map(String.init) ?? "") : []
        guard let document = documentID else {return}
        let shift = canvasView.shiftState
        let sentenceStart = profile.value.options.capitalize && languageFieldAllowed &&
            inputProxy.autocapitalizationType != UITextAutocapitalizationType.none &&
            (start?.before.isEmpty != false || [". ","? ","! ","\n"].contains{start?.before.hasSuffix($0)==true})
        clearEmojiOffer()
        generation += 1
        let ticket = generation
        let epoch=appearanceEpoch
        pendingGlide=PendingGlide(mode:requestMode,ticket:ticket,document:document,anchor:start)
        let decoder = engine
        DispatchQueue.global(qos:.userInitiated).async {
            let began=CACurrentMediaTime()
            var flags:UInt32=0
            let decoded = decoder.decodeSwipeSync(points:points,durationMs:durationMs,prevWord:prev,maxOut:8,times:times,aspect:aspect) { flags=$0 }
            let route=flags
            let elapsed=(CACurrentMediaTime()-began)*1000
            let ranked = decoded.map { item -> SuggestionItem in
                let boost:Float = learned.contains(item.word) ? 0.45 : 0
                let word:String
                if shift==2 {word=item.word.uppercased()}
                else if shift==1 || sentenceStart {word=item.word.prefix(1).uppercased()+String(item.word.dropFirst())}
                else {word=item.word}
                return SuggestionItem(word:word,score:item.score+boost,autoApply:false)
            }.sorted { $0.score > $1.score }
            let candidates = Array(ranked.prefix(8))
            DispatchQueue.main.async { [weak self] in
                guard let self, self.pendingGlide?.ticket==ticket,self.reconcileLanguageField() else {return}
                let batch=self.following
                self.cancelGlide()
                guard ticket==self.generation, self.appearanceEpoch==epoch, start==self.cursor(), self.fieldMode==requestMode, self.floating==nil,
                      self.documentID==document,
                      self.inputProxy.selectedText?.isEmpty != false else {return}
                let permitted=self.flightScopeAllowed && self.feedbackDocument==document && requestMode.allowsLanguageActions
                self.flight.record(stage:.decode,ms:elapsed,allowed:permitted)
                self.flight.event(decoded.isEmpty ? .swipeNoResult:.swipeResult,allowed:permitted)
                if route&1 != 0 {self.flight.event(.denseRoute,allowed:permitted)}
                if route&2 != 0 {self.flight.event(.fastRoute,allowed:permitted)}
                if route&64 != 0 {self.flight.event(.neuralForward,allowed:permitted)}
                if self.profile.value.options.diagnostics && self.canLearn {
                    var r=self.metrics.value.routes ?? RouteCounts()
                    r.add(route,samples:points.count,elapsed:elapsed,missed:decoded.isEmpty)
                    self.metrics.value.routes=r
                    self.metrics.schedule()
                }
                // Empty decodes must never swallow the following keys.
                var results=Array(candidates.prefix(3))
                if self.canLearn,let original=results.first,
                   let pick=self.profile.value.overrideForSwipe(original.word),
                   let index=candidates.firstIndex(where:{$0.word.lowercased()==pick}),
                   index>0, original.score-candidates[index].score<2.5 {
                    results.removeAll{$0.word.lowercased()==pick}
                    results.insert(candidates[index],at:0)
                    results=Array(results.prefix(3))
                }
                guard let top=results.first else {self.resumeInput(batch); return}
                let needsGap=start?.before.last.map { !$0.isWhitespace && !"([{“‘".contains($0) } ?? false
                let prefix = needsGap ? " " : ""
                let word = top.word
                self.count { $0.swipes+=1; $0.words+=1 }
                var revision:(original:String,replacement:String)?
                let insertion=prefix+word
                var beforeWrite=start
                var intended=start?.appending(insertion)
                if self.canLearn, self.isSwipeResult, self.swipeRevision==nil,
                   let opening=start, self.stamp==opening, opening.permits(self.currentToken),
                   opening.after?.isEmpty != false, prefix==" ",
                   let replacement=SwipeReview.pick(self.currentToken,self.suggestions,next:word,profile:self.profile.value),
                   self.cursor()==opening {
                    let old=self.currentToken
                    let replacementText=replacement+insertion
                    guard self.exchangeSwipe(old,for:replacementText,at:opening,automaticEdit:true) else {
                        self.resetEditing()
                        return
                    }
                    // One host insertion avoids navigating between the
                    // retrospective correction and the next swipe word.
                    beforeWrite=self.replacing(old,with:"",at:opening)
                    intended=self.replacing(old,with:replacementText,at:opening)
                    revision=(old,replacement)
                } else {
                    if intended==nil {
                        // Some empty/transient proxies return nil before a
                        // first edit. Only a matching visible acknowledgement
                        // can bind the resulting swipe to that context.
                        let empty=CursorStamp(id:document,before:"",after:String((self.inputProxy.documentContextAfterInput ?? "").prefix(32)))
                        intended=empty.appending(insertion)
                    }
                    self.inputProxy.insertText(insertion)
                }
                guard self.connected,self.appearanceEpoch==epoch,self.documentID==document,
                      self.fieldMode==requestMode,let intended else {
                    self.resetEditing()
                    return
                }
                if shift == 1 {self.canvasView.shiftState=0}
                self.resetEditing()
                let live=self.cursor()
                guard self.connected,self.appearanceEpoch==epoch else {return}
                if Self.matchesCommit(live,intended,suffix:insertion),let live {
                    self.publishSwipe(word:word,insertion:insertion,revision:revision,results:results,live:live,batch:batch,mode:requestMode)
                } else if live==beforeWrite || live==start {
                    // Preserve already released keys and new input order for
                    // one bounded delayed acknowledgement; no stale cursor
                    // authorizes an automatic replacement or an implicit gap.
                    let ackTicket=self.generation
                    self.pendingGlide=PendingGlide(mode:requestMode,ticket:ackTicket,document:document,anchor:beforeWrite,
                                                   acknowledgement:intended,suffix:insertion,extraEcho:start)
                    self.following=batch
                    let choices=results,finalRevision=revision
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.035) { [weak self] in
                        guard let self,self.pendingGlide?.ticket==ackTicket,self.pendingGlide?.acknowledgement != nil else {return}
                        let queued=self.following
                        self.cancelGlide()
                        guard self.generation==ackTicket,self.fieldMode==requestMode,
                              let live=self.acknowledgedCursor(intended,suffix:insertion,epoch:epoch),self.fieldMode==requestMode else {
                            self.resetEditing()
                            return
                        }
                        self.publishSwipe(word:word,insertion:insertion,revision:finalRevision,results:choices,live:live,batch:queued,mode:requestMode)
                    }
                }
                // A demonstrably unrelated same-UUID context is neither an
                // acknowledgement nor an echo. Old queued actions stay inert.
            }
        }
    }

    private func publishSwipe(word:String,insertion:String,revision:(original:String,replacement:String)?,
                              results:[SuggestionItem],live:CursorStamp,batch:[FollowingInput],mode:CanvasFieldMode) {
        guard mode.allowsLanguageActions,fieldMode==mode,connected,documentID==live.id else {return}
        swipeRevision=revision
        gapSeamMask=0
        currentToken=word
        stamp=live
        isSwipeResult=true
        swipeInsertion=insertion
        suggestions=results
        rebuildToolbar()
        if documentID==live.id,fieldMode==mode {resumeInput(batch)}
    }

    private static func matchesCommit(_ live:CursorStamp?,_ intended:CursorStamp,suffix:String)->Bool {
        let relevant=String(suffix.suffix(96))
        guard let live,live.id==intended.id,live.after==intended.after,
              live.before.hasSuffix(relevant) else {return false}
        return live==intended || (min(live.before.count,intended.before.count)>=relevant.count+4 &&
            (live.before.hasSuffix(intended.before) || intended.before.hasSuffix(live.before)))
    }
    private func acknowledgedCursor(_ intended:CursorStamp,suffix:String,epoch:UInt64)->CursorStamp? {
        guard connected,appearanceEpoch==epoch,let live=cursor(),appearanceEpoch==epoch,
              Self.matchesCommit(live,intended,suffix:suffix) else {return nil}
        return live
    }
    private func replacing(_ old:String,with new:String,at anchor:CursorStamp)->CursorStamp {
        CursorStamp(id:anchor.id,before:String(anchor.before.dropLast(old.count)),after:anchor.after).appending(new)
    }
    private func verifiedResult(_ intended:CursorStamp,suffix:String)->CursorStamp {
        acknowledgedCursor(intended,suffix:suffix,epoch:appearanceEpoch) ?? intended
    }

    // A proxy may synchronously change the active app or selection inside
    // deleteBackward(). Never finish the replacement in a different field.
    private func replaceSuffix(_ old:String, with new:String, at anchor:CursorStamp,
                               manualDeletion:Bool=false,automaticEdit:Bool=false) -> Bool {
        let mode=fieldMode
        // Word-drag remains a deliberate operation in e.g. a URL, but
        // cannot display or traverse a sensitive field or change policy.
        guard (!automaticEdit || mode.allowsAutomaticCorrection),
              (mode.allowsLanguageActions || (manualDeletion && new.isEmpty && mode == .literal)),
              !editingHost,connected,old.count<=96,anchor.before.hasSuffix(old),cursor()==anchor else {return false}
        let epoch=appearanceEpoch
        editingHost=true
        defer {editingHost=false}
        // A document identifier can remain unchanged when a host moves
        // the cursor or replaces its text during one delete. Recognize only
        // the original and already attempted shrinking contexts; delayed
        // echoes are allowed, but never a new unrelated context or right side.
        var attempted:Set<String>=[anchor.before]
        var shrinking=anchor.before
        func knownEcho(_ left:String)->Bool {
            let count=left.count
            return attempted.contains(left) || (count>=4 && attempted.contains(where:{ expected in
                expected.count>=4 && (left.hasSuffix(expected) || expected.hasSuffix(left))
            }))
        }
        func current() -> UITextDocumentProxy? {
            let p=inputProxy
            guard Self.safeID(p)==anchor.id,epoch==appearanceEpoch,connected,
                  Self.fieldMode(p)==mode else {return nil}
            let before=p.documentContextBeforeInput
            guard Self.fieldMode(p)==mode else {return nil}
            // UIKit legitimately reports nil once the last character before
            // the cursor was removed. Only that known-empty state qualifies.
            guard before != nil || shrinking.isEmpty else {return nil}
            let left=String((before ?? "").suffix(96))
            let right=String((p.documentContextAfterInput ?? "").prefix(32))
            guard right==anchor.after,knownEcho(left),p.selectedText?.isEmpty != false,Self.safeID(p)==anchor.id,
               epoch==appearanceEpoch,connected,Self.fieldMode(p)==mode else {return nil}
            return p
        }
        for _ in old {
            guard let proxy=current() else {interruptInput();return false}
            proxy.deleteBackward()
            shrinking=String(shrinking.dropLast())
            attempted.insert(shrinking)
        }
        guard let proxy=current() else {interruptInput();return false}
        if new.isEmpty {return true}
        proxy.insertText(new)
        guard connected,epoch==appearanceEpoch,documentID==anchor.id,
              fieldMode==mode else {interruptInput();return false}
        let intended=replacing(old,with:new,at:anchor)
        let live=cursor()
        guard fieldMode==mode else {interruptInput();return false}
        if Self.matchesCommit(live,intended,suffix:new) {return true}
        // The final insert can itself navigate within the same UUID. A
        // known older delete echo is not authorization to learn/undo, but
        // is compatible with a successful pending insertion.
        if let live,live.id==anchor.id,live.after==anchor.after,knownEcho(live.before) {return true}
        if live==nil,shrinking.isEmpty,proxy.selectedText?.isEmpty != false,
           proxy.documentContextBeforeInput==nil,
           String((proxy.documentContextAfterInput ?? "").prefix(32))==anchor.after,
           connected,epoch==appearanceEpoch,documentID==anchor.id,fieldMode==mode {return true}
        interruptInput()
        return false
    }

    private func exchangeSwipe(_ old:String,for new:String,at anchor:CursorStamp,automaticEdit:Bool=false)->Bool {
        guard anchor.permits(old),anchor==cursor(), old.count<=57 else {return false}
        return replaceSuffix(old,with:new,at:anchor,automaticEdit:automaticEdit)
    }
    private func handleBackspace() {
        guard languageFieldAllowed else {
            // Explicit deletion is literal in URL/OTP fields. No cursor,
            // undo, context recovery or suggestion query is needed.
            inputProxy.deleteBackward()
            reconcileLanguageField()
            return
        }
        if let pair=swipeRevision,let expected=stamp,expected==cursor(),
           expected.permits(pair.replacement+swipeInsertion) {
            let inserted=swipeInsertion
            let old=pair.replacement+inserted,new=pair.original+inserted,epoch=appearanceEpoch
            if exchangeSwipe(old,for:new,at:expected),
               let live=acknowledgedCursor(replacing(old,with:new,at:expected),suffix:new,epoch:epoch) {
                reject(pair.original,pair.replacement)
                swipeRevision=nil
                stamp=live
            } else { resetEditing() }
            return
        }
        if isSwipeResult, let expected = stamp, expected == cursor(), !swipeInsertion.isEmpty,
           expected.before.hasSuffix(swipeInsertion), expected.permits(currentToken) {
            let inserted = swipeInsertion
            resetEditing()
            guard replaceSuffix(inserted,with:"",at:expected) else {return}
            resumeSuggestions()
            return
        }
        clearContactTrace()
        taps.removeAll()
        if profile.value.options.undo, let undo = lastAutoUndo, let expected = undoStamp, expected == cursor(),
           expected.before.hasSuffix(undo.appliedWord + undo.trailingSeparator) {
            let extras=priorChoices
            let restored=undo.originalTyped + undo.trailingSeparator
            let prior=String(expected.before.dropLast(undo.appliedWord.count+undo.trailingSeparator.count))
            let target=CursorStamp(id:expected.id,before:prior,after:expected.after).appending(restored)
            resetEditing()
            let epoch=appearanceEpoch
            let removed=undo.appliedWord+undo.trailingSeparator
            let empty=CursorStamp(id:expected.id,before:prior,after:expected.after)
            guard replaceSuffix(removed,with:restored,at:expected) else {return}
            confirmHostEdit(target,suffix:restored,epoch:epoch,echoes:[expected,empty]) { [weak self] live in
                self?.finishAutoUndo(undo,extras:extras,live:live)
            }
            return
        }
        let continuing = stamp != nil && stamp == cursor() && !currentToken.isEmpty
        let revision = generation
        let beforeDelete=cursor()
        sendingLiteral=true
        inputProxy.deleteBackward()
        sendingLiteral=false
        // Changing the host selection may synchronously invalidate our token.
        guard revision == generation else { return }
        if continuing, !currentToken.isEmpty, let old=beforeDelete {
            currentToken.removeLast()
            if !currentToken.isEmpty {
                let live=cursor()
                let shortened=CursorStamp(id:old.id,before:String(old.before.dropLast()),after:old.after)
                if live==old || live==nil {
                    // The host may still be returning the pre-delete text.
                    pendingEcho=old
                    refreshSuggestionsAsync(expected:shortened)
                } else if live?.id==old.id && live?.after==old.after && live?.before.hasSuffix(shortened.before)==true {
                    pendingEcho=nil
                    refreshSuggestionsAsync(expected:live)
                } else {resetEditing();resumeSuggestions()}
                return
            }
        }
        resetEditing(keepStrip:true)
        resumeSuggestions()
        if suggestions.isEmpty {rebuildToolbar()}
    }

    private func finishAutoUndo(_ undo:UndoRecord,extras:[String],live:CursorStamp) {
        count { $0.undos+=1 }
        guard profile.value.shortcuts?[undo.originalTyped] == nil else {return}
        if !undo.manualGapSeam {reject(undo.originalTyped.lowercased(),undo.appliedWord.lowercased())}
        guard profile.value.options.suggestions else {return}
        stamp=live
        restoredChoice=undo
        var alternatives=[undo.originalTyped,undo.appliedWord]
        if undo.appliedWord.hasSuffix("n't") {
            let stem=String(undo.appliedWord.dropLast(3))
            let expanded=["ca":"can","wo":"will","sha":"shall"][stem] ?? stem
            alternatives.append(expanded+" not")
        }
        for word in extras where !alternatives.contains(word) {alternatives.append(word)}
        suggestions=alternatives.prefix(3).map{SuggestionItem(word:$0,score:1,autoApply:false)}
        rebuildToolbar()
    }

    // Early releases counted repeated mistakes as learned vocabulary.
    // Do not delete user data. Only rescue reviewed, unambiguous slips,
    // with pins, explicit rejections and approved fixes taking precedence.
    // A small canonical vocabulary keeps cold-start corrections available
    // before the main index opens. Ambiguous neighbour paths stay literal.
    private static func coldCorrection(_ token:String)->String? {
        // Exact precomputed results of the existing swap/neighbour rules.
        // The generator preserves uniqueness, precedence and ranked guards.
        return ColdRankedLiterals.corrections[token]
    }
    // Use the bounded, same-document cursor stamp, not sanitized previous
    // words: shell prompts/options contain meaningful punctuation. A literal
    // command must survive even the cold fallback and a late ranking result.
    private func shellLiteralContext(_ token:String)->Bool {
        guard !token.isEmpty, let expected=stamp,expected.permits(token) else {return false}
        let before=String(expected.before.dropLast(token.count))
        return before.withCString {gb_engine_shell_literal_context($0)}
    }
    private func permitsCorrection(_ typed:String,_ lookup:String)->Bool {
        let p=profile.value
        guard languageFieldAllowed,!profile.hasRejection(lookup),!profile.hasRejection(typed),
              !p.pins.contains(typed),!p.pins.contains(lookup) else {return false}
        // Explicitly reviewed user fixes still win. Independently attested
        // literals must be protected even during the cold/native-busy path;
        // the static lookup does not need to load the ranking engine.
        if p.approvedFixes?[lookup] != nil {return true}
        if shellLiteralContext(typed) {return false}
        if lookup.utf8.count>=3,lookup.utf8.count<=20,
           lookup.withCString({gb_engine_is_attested_literal($0)}) {return false}
        // Old profiles may count unpunctuated negative contractions as
        // learned words. An implicit count is not an explicit keep decision.
        // Do not override pins, rejections, shell or attested literal guards.
        return Self.coldCorrection(lookup) != nil || Self.unambiguousNegativeOmission(lookup) ||
            ((p.words[lookup] ?? 0)<3 && (p.words[typed] ?? 0)<3)
    }
    private static let immediateCorrections = [
        "dont":"don't", "cant":"can't", "im":"I'm", "youre":"you're",
        "isnt":"isn't", "arent":"aren't", "doesnt":"doesn't", "wasnt":"wasn't",
        "werent":"weren't", "havent":"haven't", "hasnt":"hasn't", "hadnt":"hadn't",
        "shouldnt":"shouldn't", "wouldnt":"wouldn't", "couldnt":"couldn't", "wont":"won't",
        "mustnt":"mustn't", "neednt":"needn't", "mightnt":"mightn't",
        "youll":"you'll", "youve":"you've", "ive":"I've", "theyre":"they're",
        "theyve":"they've", "weve":"we've", "whats":"what's","thats":"that's",
        "itll":"it'll", "whos":"who's", "theres":"there's","heres":"here's",
        "shes":"she's", "hes":"he's", "shouldve":"should've", "couldve":"could've", "wouldve":"would've",
        "didnt":"didn't", "inthe":"in the", "alot":"a lot", "thankyou":"thank you"
    ]

    // 'cant' and 'wont' are real standalone English words too; never
    // override learned counts for those ambiguous spellings.
    private static func unambiguousNegativeOmission(_ token:String)->Bool {
        token != "cant" && token != "wont" &&
            immediateCorrections[token]?.hasSuffix("n't") == true
    }

    // Cold-start fallback for dropped doubles in frequent words. Include
    // only reviewed pairs where the shortened spelling is not another word.
    private static let droppedDoubles:[String:String] = {
        var fixes=[String:String]()
        for word in ["message","messages","messaging","address","addresses","different","difference","necessary","success","successful","tomorrow","really","getting","settings","running","written","happening","beginning","suggestion","suggestions","screenshot","screenshots","correct","correction","corrections","autocorrect","spelling","possible","actually","finally","better","button","buttons"] {
            let chars=Array(word)
            for i in 1..<chars.count where chars[i]==chars[i-1] {
                var variant=chars
                variant.remove(at:i)
                fixes[String(variant)]=word
            }
        }
        return fixes
    }()

    // Fast thumb rolls can repeat the final key instead of its neighbour.
    // These reviewed stems stay available while the full index warms up.
    private static let rolledEndings:[String:String] = {
        var fixes=[String:String]()
        for word in "after later never better under over other every ever before answer remember together either another number power keyboard already really always everything correct typing working coming message because people something should could would about please again".split(separator:" ") {
            let letters=Array(word)
            let last=letters.count-1
            for i in (last-1)...last {
                var variant=letters
                variant[i]=letters[i==last ? last-1 : last]
                if variant != letters, String(variant).range(of:"(.)\\1\\1",options:.regularExpression)==nil {
                    fixes[String(variant)]=String(word)
                }
            }
        }
        return fixes
    }()

    // Handle a missing 'l' or an adjacent swap in a modal verb before
    // restoring the apostrophe. Ambiguous or repeated forms stay literal.
    private static func instant(_ token:String)->String? {
        if let slip=coldCorrection(token) {return slip}
        if let match=immediateCorrections[token] ?? droppedDoubles[token] ?? rolledEndings[token] {return match}
        guard token.count>=6,token.count<=8,
              token.hasSuffix("nt") || token.hasSuffix("ve"),
              token.allSatisfy({$0.isASCII && $0.isLowercase}) else {return nil}
        let input=Array(token.dropLast(2))
        for stem in ["should","would","could"] {
            let base=Array(stem)
            guard base.first==input.first else {continue}
            if input.count==base.count-1 {
                for i in 1..<base.count {
                    var variant=base
                    variant.remove(at:i)
                    if variant==input {return immediateCorrections[stem+String(token.suffix(2))]}
                }
            } else if input.count==base.count {
                for i in 1..<(base.count-1) {
                    var variant=base
                    variant.swapAt(i,i+1)
                    if variant==input {return immediateCorrections[stem+String(token.suffix(2))]}
                }
            }
        }
        return nil
    }

    private func present(_ word:String)->String {
        autoInitial ? String(word.prefix(1)).uppercased()+String(word.dropFirst()) : word
    }
    // An automatic sentence capital is not permission to rewrite later
    // explicit Shift/caps-lock letters or manually capitalized titles.
    private func isSentenceCapital(_ token:String)->Bool {
        autoInitial && token.first?.isUppercase==true && token.dropFirst().allSatisfy({$0.isLowercase})
    }
    private func correction(for token:String,previous:String) -> String? {
        let p=profile.value
        let sentenceCapital=isSentenceCapital(token)
        let lookup=sentenceCapital ? token.lowercased() : token
        guard !manualOnly,p.correct,automaticCorrectionAllowed,!isSwipeResult,!token.isEmpty,token.count<=28,
              permitsCorrection(token,lookup) else {return nil}
        if let saved=p.approvedFixes?[lookup] {return present(saved)}
        if !sentenceCapital && token.contains(where:{$0.isUppercase}) {return nil}
        // Same sanitized previous words as the strip. Do not run a separate
        // title-case text-only lookup that ignores actual contacts, a warm
        // leader, or full contextual evidence.
        let history=stamp.map { $0.before.dropLast(token.count).split(whereSeparator:{!$0.isLetter}).suffix(2).map(String.init) }
        let context=history?.joined(separator:" ") ?? previous
        let prior=history.map{$0.last ?? ""} ?? previous
        if p.options.mixed != false,let place=MixedWords.extraLetterPlace(lookup) {return place}
        if p.options.mixed != false && MixedWords.preserves(lookup,after:prior) {return nil}
        if let saved=Self.instant(lookup) {return present(saved)}
        let top=automatic ?? engine.boundaryCandidate(token:lookup,previous:context,points:contacts)
        guard let top,top.autoApply,present(top.word) != token else {return nil}
        // The asynchronous strip may add a manual local completion. The
        // immediate boundary must use the same permission gate, so typing
        // speed cannot silently turn that completion into an autocorrection.
        if p.options.mixed != false,MixedWords.blocksNativePrefixCandidate(top.word,typed:lookup,after:prior) {return nil}
        return present(top.word)
    }

    // Rebuild only from a fresh, complete suffix. Text already present
    // when we opened is never eligible for automatic replacement.
    private func resumeSuggestions() {
        guard connected,!sendingLiteral, currentToken.isEmpty, suggestions.isEmpty,
              pendingGlide==nil,pendingHostConfirmation==nil,pendingPeriod==nil,undoStamp==nil,
              floating==nil, resizeBar==nil, activeDrawer == .none,
              profile.value.options.suggestions, languageFieldAllowed,
              let live=cursor(), live.after?.isEmpty != false || live.after?.first?.isWhitespace == true else {return}
        if live.before.hasSuffix(" ") {
            predictNext("")
            return
        }
        let token=String(live.before.reversed().prefix(while:{$0.isLetter}).reversed())
        guard Profile.allowed(token),live.permits(token) else {return}
        gapSeamMask=0
        currentToken=token
        manualOnly=true
        refreshSuggestionsAsync(expected:live)
    }

    private func predictNext(_ word:String, retry:Bool=true) {
        guard profile.value.options.suggestions,languageFieldAllowed,
              inputProxy.selectedText?.isEmpty != false, currentToken.isEmpty else {return}
        guard let expected=cursor(),expected.before.hasSuffix(" ") else {
            // Some hosts report the old text until after insertText returns.
            rebuildToolbar()
            if retry, let document=documentID {
                let ticket=generation
                DispatchQueue.main.asyncAfter(deadline:.now()+0.035) { [weak self] in
                    guard let self,self.generation==ticket,self.documentID==document,
                          self.suggestions.isEmpty else {return}
                    self.predictNext(word,retry:false)
                }
            }
            return
        }
        guard expected.after?.isEmpty != false || expected.after?.first?.isWhitespace == true else {rebuildToolbar();return}
        let prior=expected.before.split(whereSeparator:{$0.isWhitespace}).last.map(String.init) ?? ""
        guard !prior.isEmpty, !prior.contains("@"), !prior.contains("/"),
              prior.contains(where:{$0.isLetter}) else {rebuildToolbar();return}
        let word=word.isEmpty ? prior : word
        let history=expected.before.split(whereSeparator:{!$0.isLetter}).suffix(2).joined(separator:" ")
        let learned=profile.value.next(word).filter {
            Self.coldCorrection($0)==nil || profile.value.pins.contains($0) || profile.hasRejection($0)
        }
        let mixed=profile.value.options.mixed != false ? MixedWords.candidates(word,"") : []
        let previous=history.lowercased().split(separator:" ").dropLast().last.map(String.init) ?? ""
        let localFirst=MixedWords.roman.contains(previous) || MixedWords.roman.contains(word.lowercased()) ||
            MixedWords.telugu.contains(word.lowercased())
        let ticket=generation, requestMode=fieldMode
        guard requestMode.allowsLanguageActions else {return}
        // Keep taps tied to this exact cursor even before the worker returns.
        let fallback=["I","the","and","to"].filter{$0.lowercased() != word.lowercased()}
        stamp=expected
        suggestions=fallback.prefix(3).map{SuggestionItem(word:$0,score:0,autoApply:false)}
        rebuildToolbar()
        requestEmojiOffer(expected,mode:requestMode)
        engine.suggestAsync(token:"",prevWord:history) { [weak self] items in
            guard let self,self.fieldMode==requestMode,self.generation==ticket,self.currentToken.isEmpty,self.cursor()==expected,self.fieldMode==requestMode else {return}
            var seen=Set<String>()
            let general=items.map{$0.word}
            let choices=learned+(localFirst ? mixed+general : general+mixed)+fallback
            let words=choices.filter{seen.insert($0.lowercased()).inserted}
            guard !words.isEmpty else {self.rebuildToolbar();return}
            self.stamp=expected
            self.suggestions=words.prefix(3).map{SuggestionItem(word:$0,score:1,autoApply:false)}
            self.rebuildToolbar()
        }
    }

    @discardableResult
    private func commitBoundary(separator:String,armQuickPeriod:Bool=false) -> CursorStamp? {
        guard languageFieldAllowed else {
            // No preceding-word/context inspection in a protected field.
            // This is the user's literal separator, not a correction.
            inputProxy.insertText(separator)
            reconcileLanguageField()
            return nil
        }
        let token = currentToken
        let prev = previousWordBeforeCurrentToken()
        let expected = stamp
        let shellLiteral=shellLiteralContext(token)
        let safe = !manualOnly && languageFieldAllowed && expected != nil && expected == cursor() && expected?.permits(token) == true
        let keepStrip=safe && separator==" " && profile.value.options.suggestions && profile.value.shortcuts?[token]==nil
        if safe && !isSwipeResult && !token.isEmpty { count { $0.words+=1 } }
        let shortcut=isSwipeResult || !automaticCorrectionAllowed ? nil : profile.value.shortcuts?[token]
        if safe, separator != "\n", let expected,
           let replacement = shortcut ?? correction(for:token,previous:prev), cursor() == expected {
            if shortcut == nil { count { $0.corrections+=1 } }
            let prefix = String(expected.before.dropLast(token.count))
            let result = CursorStamp(id:expected.id,before:prefix,after:expected.after).appending(replacement + separator)
            let alternatives=suggestions.map{$0.word}
            let epoch=appearanceEpoch
            resetEditing(keepStrip:keepStrip)
            guard replaceSuffix(token,with:replacement+separator,at:expected,automaticEdit:true) else {return nil}
            priorChoices=alternatives
            undoStamp = verifiedResult(result,suffix:replacement+separator)
            if separator==" " && shortcut==nil {predictNext(replacement)}
            lastAutoUndo = UndoRecord(originalTyped:token,appliedWord:replacement,trailingSeparator:separator,contextFingerprint:currentContextFingerprint())
            return armQuickPeriod ? acknowledgedCursor(result,suffix:replacement+separator,epoch:epoch) : nil
        }
        // Capture eligible learning before calling the host, but commit it
        // only after the exact same field acknowledges the literal and boundary.
        // In particular, a successful insertText call is not an acknowledgement.
        let epoch=appearanceEpoch
        let origin=expected?.id ?? documentID
        let boundaryAnchor=drainingInputDepth>0 ? cursor() : (armQuickPeriod ? (safe ? expected : cursor()) : nil)
        let queuedAnchor=drainingInputDepth>0 ? boundaryAnchor:nil
        let eligible=safe && canLearn
        let evaluated=automatic
        let uncertain=evaluated.map { $0.word != token && !$0.word.hasPrefix(token) } ?? false
        let teach=eligible && !shellLiteral && ((evaluated != nil && !uncertain) || !profile.value.correct)
        var acceptedTaps=[TapPoint]()
        if eligible,profile.value.options.adapt,!isSwipeResult,!taps.isEmpty,taps.count==token.count,
           automatic?.word.lowercased()==token.lowercased() || profile.value.pins.contains(token) {
            acceptedTaps=taps
            if separator==" ",let point=canvasView.lastTap {acceptedTaps.append(point)}
        }
        guard languageFieldAllowed else {interruptInput();reconcileLanguageField();return nil}
        inputProxy.insertText(separator)
        resetEditing(keepStrip:keepStrip)
        guard connected,appearanceEpoch==epoch,documentID==origin else {interruptInput();return nil}
        if !languageFieldAllowed {reconcileLanguageField();return nil}
        if let queuedAnchor {
            let observed=cursor()
            if observed != queuedAnchor && !Self.matchesCommit(observed,queuedAnchor.appending(separator),suffix:separator) {
                interruptInput()
                return nil
            }
        }
        if let expected,teach || !acceptedTaps.isEmpty {
            let intended=expected.appending(separator)
            let suffix=token+separator
            let ticket=generation
            if !confirmBoundaryLearning(intended,suffix:suffix,epoch:epoch,token:token,prev:prev,
                                       teach:teach,points:acceptedTaps),cursor()==expected {
                // Give a delayed proxy echo a single bounded chance to
                // acknowledge, never at the expense of an intervening edit.
                let points=acceptedTaps
                DispatchQueue.main.asyncAfter(deadline:.now()+0.035) { [weak self] in
                    guard let self,self.generation==ticket else {return}
                    _=self.confirmBoundaryLearning(intended,suffix:suffix,epoch:epoch,token:token,
                                                   prev:prev,teach:teach,points:points)
                }
            }
        }
        if separator==" " {
            predictNext(token)
            if armQuickPeriod,let boundaryAnchor,
               let live=acknowledgedCursor(boundaryAnchor.appending(separator),suffix:separator,epoch:epoch),
               live != boundaryAnchor {return live}
        }
        return nil
    }

    @discardableResult
    private func confirmBoundaryLearning(_ intended:CursorStamp,suffix:String,epoch:UInt64,
                                         token:String,prev:String,teach:Bool,points:[TapPoint])->Bool {
        guard connected,appearanceEpoch==epoch,canLearn,let live=cursor(),
              live.id==intended.id,live.after==intended.after,live.before.hasSuffix(suffix) else {return false}
        // Some hosts expose a shorter rolling context. Require either exact
        // agreement or the complete suffix plus at least four shared characters
        // of left context. A same-UUID replacement with unrelated text is not a
        // valid learning acknowledgement.
        let same=live==intended || (min(live.before.count,intended.before.count)>=suffix.count+4 &&
            (live.before.hasSuffix(intended.before) || intended.before.hasSuffix(live.before)))
        guard same,canLearn else {return false}
        if !points.isEmpty,profile.value.options.adapt {
            metrics.value.accept(points)
            metrics.schedule()
        }
        if teach {learn(token,prev:prev)}
        return true
    }

    // Both presentation and an explicit release must still match the exact
    // current physical marker and the two intact halves. No inferred remote
    // edit, punctuation or learned spelling is allowed to enter this path.
    private func validGapSeam(_ word:String,token:String,mask:UInt32)->Bool {
        guard token.count>=5,token.count<=25,token.utf8.count==token.count,
              token.allSatisfy({$0.isASCII && $0.isLowercase}),mask.nonzeroBitCount>0,
              mask.nonzeroBitCount<=2,contacts.count==token.count,
              (mask >> token.count)==0 else{return false}
        let halves=word.split(separator:" ",omittingEmptySubsequences:false)
        guard halves.count==2,halves[0].count>=2,halves[1].count>=2,
              halves[0].count+halves[1].count+1==token.count else{return false}
        let index=halves[0].count
        return (mask & (UInt32(1)<<index)) != 0 &&
            token.prefix(index)==halves[0] && token.suffix(halves[1].count)==halves[1]
    }

    private func refreshSuggestionsAsync(expected:CursorStamp?) {
        clearEmojiOffer()
        automatic = nil
        generation += 1
        let ticket = generation
        let token = currentToken
        let titleCase=token.first?.isUppercase==true && token.dropFirst().allSatisfy({$0.isLowercase})
        let manualCase=token.contains(where:{$0.isUppercase}) && !isSentenceCapital(token)
        let lookup=titleCase ? token.lowercased() : token
        let requestMode=fieldMode
        guard requestMode.allowsLanguageActions,token.count <= 28, let expected else {resetEditing();return}
        if !expected.permits(token) {
            guard expected.compoundTail(token) else {resetEditing();return}
            manualOnly=true
        }
        stamp = expected
        let shellLiteral=shellLiteralContext(token)
        let history = expected.before.dropLast(token.count).split(whereSeparator:{ !$0.isLetter }).suffix(2)
        let prev = history.last.map(String.init) ?? ""
        // Keep the strip in place during asynchronous ranking. Invalidate every
        // old target synchronously, so a fast tap never inserts a stale word.
        suggestions=[SuggestionItem(word:token,score:0,autoApply:false)]
        if !manualCase,let fixed=profile.value.approvedFixes?[lookup] ?? Self.instant(lookup),permitsCorrection(token,lookup),
           (profile.value.options.mixed == false || profile.value.approvedFixes?[lookup] != nil || !MixedWords.preserves(lookup,after:prev)) {
            let immediate=SuggestionItem(word:present(fixed),score:12,autoApply:profile.value.correct && requestMode.allowsAutomaticCorrection && !manualOnly)
            suggestions.insert(immediate,at:0)
            automatic=requestMode.allowsAutomaticCorrection ? immediate : nil
        }
        rebuildToolbar()
        requestEmojiOffer(expected,mode:requestMode,shellLiteral:shellLiteral)
        let span=prev+" "+token
        let leftContext=expected.before.dropLast(span.count)
        let mayJoin = !shellLiteral && !manualOnly && !autoInitial && token.count>=2 && prev.count>=2 &&
            span.count<=19 && expected.before.hasSuffix(span) &&
            (leftContext.isEmpty || leftContext.last?.isWhitespace==true) &&
            span.allSatisfy { $0==" " || ($0.isASCII && $0.isLowercase) } &&
            !MixedWords.preserves(prev,after:"") && !profile.value.pins.contains(prev) &&
            !profile.value.pins.contains(lookup) && !profile.hasRejection(lookup)
        let seamMask:UInt32 = gapSeamMask != 0 && gapSeamMask.nonzeroBitCount<=2 &&
            !shellLiteral && !manualOnly && !manualCase && !isSwipeResult && token==lookup &&
            profile.value.correct && profile.value.shortcuts?[token]==nil &&
            profile.value.approvedFixes?[lookup]==nil &&
            (profile.value.options.mixed==false || !MixedWords.preserves(lookup,after:prev)) &&
            permitsCorrection(token,lookup) ? gapSeamMask : 0
        engine.suggestAsync(token:lookup,prevWord:history.joined(separator:" "),points:contacts,
                            joinLeft:mayJoin ? prev : nil,gapSeamMask:seamMask) { [weak self] items in
            guard let self,self.fieldMode==requestMode, self.generation == ticket, self.stamp == expected else { return }
            var ranked = items.filter{$0.replacesSuffix==nil && !$0.isGapSeam}.map{ SuggestionItem(word:self.present($0.word),score:$0.score,autoApply:$0.autoApply) }
            if titleCase && manualCase {
                ranked=ranked.map { SuggestionItem(word:String($0.word.prefix(1)).uppercased()+String($0.word.dropFirst()),score:$0.score,autoApply:false) }
            }
            if let raw = self.profile.value.approvedFixes?[lookup] ?? Self.instant(lookup),
               self.permitsCorrection(token,lookup) {
                let known=titleCase && manualCase ? String(raw.prefix(1)).uppercased()+String(raw.dropFirst()) : self.present(raw)
                ranked.removeAll { $0.word == known }
                ranked.insert(SuggestionItem(word:known,score:12,autoApply:self.profile.value.correct && !manualCase),at:0)
            }
            if self.profile.value.options.mixed != false && self.profile.value.approvedFixes?[lookup]==nil {
                if MixedWords.preserves(lookup,after:prev) {
                    ranked.removeAll{$0.autoApply}
                }
                // A two-letter English prefix is not sufficient evidence
                // to displace the primary completion with an unrelated place.
                let localContext=MixedWords.telugu.contains(prev.lowercased()) || MixedWords.roman.contains(prev.lowercased())
                if !localContext && lookup.count<=2 {
                    ranked.removeAll { item in
                        let key=item.word.lowercased()
                        return key != lookup.lowercased() && (MixedWords.telugu.contains(key) ||
                            MixedWords.regionalPlaces.contains(key))
                            && !self.profile.value.pins.contains(item.word)
                    }
                }
                let mixedSuggestion=MixedWords.auxiliaryPrefix(prev,lookup)
                if let place=MixedWords.extraLetterPlace(lookup),self.permitsCorrection(token,lookup) {
                    ranked.removeAll{$0.word==place}
                    ranked.insert(SuggestionItem(word:place,score:10,autoApply:self.profile.value.correct && !self.manualOnly),at:0)
                } else {
                    let nearby=MixedWords.nearbyPlace(lookup)
                    if let extra=nearby ?? mixedSuggestion {
                        // A manual prefix completion must not downgrade an
                        // identical, independently confident native leader.
                        // A fuzzy place guess deliberately stays manual.
                        let confirmed=nearby==nil && MixedWords.mayReuseNativePrefix(extra,after:prev) && ranked.first?.autoApply==true &&
                            ranked.first?.word.lowercased()==extra.lowercased()
                        if !confirmed {
                            ranked.removeAll{$0.word.lowercased()==extra.lowercased()}
                            let slot=ranked.first?.autoApply==true ? 1 : (localContext || lookup.count>=6 ? 0 : min(1,ranked.count))
                            ranked.insert(SuggestionItem(word:self.present(extra),score:2,autoApply:false),at:slot)
                        }
                    }
                }
            }
            if self.profile.hasRejection(lookup) {ranked.removeAll{$0.autoApply}}
            if manualCase {
                ranked=ranked.map{SuggestionItem(word:$0.word,score:$0.score,autoApply:false)}
            }
            if shellLiteral && self.profile.value.approvedFixes?[lookup]==nil {
                ranked=ranked.filter{$0.word != token}.map {
                    SuggestionItem(word:$0.word,score:$0.score,autoApply:false)
                }
                ranked.insert(SuggestionItem(word:token,score:10,autoApply:false),at:0)
            }
            let actual=self.cursor()
            guard self.fieldMode==requestMode else {return}
            guard actual == expected || self.awaitingEcho(actual,expected:expected) else {
                if !self.reanchor(actual,from:expected) { self.resetEditing() }
                return
            }
            // Keep the same ranked manual choices; never display or
            // cache an automatic replacement in a host opting out.
            if !requestMode.allowsAutomaticCorrection {
                ranked=ranked.map{SuggestionItem(word:$0.word,score:$0.score,autoApply:false)}
            }
            self.automatic = self.manualOnly || !requestMode.allowsAutomaticCorrection ? nil : ranked.first
            var list = ranked
            if let shortcut=self.profile.value.shortcuts?[token] {
                list.removeAll{$0.word==shortcut}
                let match=SuggestionItem(word:shortcut,score:20,autoApply:false)
                list.insert(match,at:0)
                self.automatic=nil
            }
            let literal = SuggestionItem(word:token,score:0,autoApply:false)
            if !list.contains(where:{ $0.word == token }) { list.insert(literal,at:min(1,list.count)) }
            if self.profile.value.shortcuts?[token]==nil,self.automatic?.autoApply != true, let next = self.profile.value.next(prev).first(where:{ $0.hasPrefix(token) && $0 != token }) {
                list.removeAll { $0.word == next }
                list.insert(SuggestionItem(word:next,score:10,autoApply:false),at:0)
            }
            if mayJoin,let joined=items.first(where:{$0.replacesSuffix==span}) {
                // Keep the single-word decision and the literal, plus a
                // separately tagged, manual repair for an accidental space.
                list=Array(list.prefix(2))
                list.append(joined)
            } else if seamMask != 0,self.gapSeamMask==seamMask,!self.manualOnly,
                      self.profile.value.correct,self.profile.value.shortcuts?[token]==nil,
                      self.profile.value.approvedFixes?[lookup]==nil,self.automatic?.autoApply != true,
                      !self.shellLiteralContext(token),self.permitsCorrection(token,lookup),
                      (self.profile.value.options.mixed==false || !MixedWords.preserves(lookup,after:prev)),
                      let seam=items.first(where:{$0.isGapSeam}),!seam.autoApply,
                      self.validGapSeam(seam.word,token:token,mask:seamMask),
                      !list.contains(where:{$0.word==seam.word}) {
                // Manual third-slot only. Preserve the primary and the raw
                // literal, including when a learned completion occupies slot two.
                list=Array(list.prefix(2))
                if !list.contains(where:{$0.word==token}) {
                    if list.count==2 {list[1]=literal} else {list.append(literal)}
                }
                list.append(seam)
            }
            self.suggestions = Array(list.prefix(3))
            self.rebuildToolbar()
        }
    }

    @objc private func didTapSuggestion(_ sender:UIButton) {
        guard sender.isDescendant(of:toolbarContainer),reconcileLanguageField() else {return}
        settleHostConfirmation(final:true)
        guard acceptsCandidateRelease(sender) else {return}
        endQuickPeriodChain()
        if suggestions.isEmpty && currentToken.isEmpty && !profile.value.options.showBar, let word=sender.currentTitle {
            guard documentID != nil,inputProxy.selectedText?.isEmpty != false,languageFieldAllowed else {return}
            inputProxy.insertText(word+" "); resetEditing(); predictNext(word); return
        }
        guard suggestions.indices.contains(sender.tag), let expected = stamp, expected == cursor(),
              currentToken.isEmpty || expected.permits(currentToken) || (manualOnly && expected.compoundTail(currentToken)) else { resetEditing(); return }
        guard candidateButtons.contains(where:{$0 === sender}), suggestions.indices.contains(sender.tag),
              stamp==expected else {return}
        let selection=suggestions[sender.tag]
        let chosen=selection.word
        if selection.isGapSeam {
            let original=currentToken
            guard !selection.autoApply,!isSwipeResult,!manualOnly,languageFieldAllowed,profile.value.correct,
                  profile.value.shortcuts?[original]==nil,profile.value.approvedFixes?[original]==nil,
                  !shellLiteralContext(original),permitsCorrection(original,original),
                  (profile.value.options.mixed==false || !MixedWords.preserves(original,after:previousWordBeforeCurrentToken())),
                  expected.permits(original),expected==cursor(),inputProxy.selectedText?.isEmpty != false,
                  validGapSeam(chosen,token:original,mask:gapSeamMask) else {resetEditing();return}
            let committed=chosen+" ",prior=String(expected.before.dropLast(original.count)),epoch=appearanceEpoch
            let target=CursorStamp(id:expected.id,before:prior,after:expected.after).appending(committed)
            let empty=CursorStamp(id:expected.id,before:prior,after:expected.after)
            resetEditing()
            guard replaceSuffix(original,with:committed,at:expected) else {return}
            // Only an acknowledged explicit tap gets an undo record. Never
            // train a joined token, the split phrase, or ambiguous touch offsets.
            confirmHostEdit(target,suffix:committed,epoch:epoch,echoes:[expected,empty]) { [weak self] live in
                guard let self else{return}
                var undo=UndoRecord(originalTyped:original,appliedWord:chosen,trailingSeparator:" ",contextFingerprint:self.currentContextFingerprint())
                undo.manualGapSeam=true
                self.undoStamp=live
                self.lastAutoUndo=undo
                self.predictNext(String(chosen.split(separator:" ").last ?? ""))
            }
            return
        }
        if let suffix=selection.replacesSuffix {
            guard !isSwipeResult, !manualOnly, !currentToken.isEmpty, languageFieldAllowed,
                  suffix.hasSuffix(" "+currentToken), expected.before.hasSuffix(suffix),
                  expected==cursor(), inputProxy.selectedText?.isEmpty != false else {resetEditing();return}
            let prior=String(expected.before.dropLast(suffix.count))
            guard prior.isEmpty || prior.last?.isWhitespace==true else {resetEditing();return}
            resetEditing()
            guard replaceSuffix(suffix,with:chosen+" ",at:expected) else {return}
            undoStamp=CursorStamp(id:expected.id,before:prior,after:expected.after).appending(chosen+" ")
            lastAutoUndo=UndoRecord(originalTyped:suffix,appliedWord:chosen,trailingSeparator:" ",contextFingerprint:currentContextFingerprint())
            return
        }
        if let undo=restoredChoice {
            let suffix=undo.originalTyped+undo.trailingSeparator
            guard expected.before.hasSuffix(suffix),expected==cursor() else {resetEditing();return}
            resetEditing()
            if chosen != undo.originalTyped {
                let value=chosen+undo.trailingSeparator,epoch=appearanceEpoch
                guard replaceSuffix(suffix,with:value,at:expected) else {return}
                if canLearn && !undo.manualGapSeam && chosen==undo.appliedWord,
                   acknowledgedCursor(replacing(suffix,with:value,at:expected),suffix:value,epoch:epoch) != nil {
                    let literal=undo.originalTyped.lowercased()
                    if profile.value.rejected.removeValue(forKey:literal) != nil {
                        syncRejection(literal)
                    }
                }
            }
            return
        }
        let prev = previousWordBeforeCurrentToken()
        let original = currentToken
        let wasSwipe = isSwipeResult
        let expectedPrefix = String(expected.before.dropLast(original.count))
        var rejectedChoice:(String,String)?
        if !wasSwipe, chosen == original, let alternate = suggestions.first(where:{ $0.word != chosen }),
           automatic?.autoApply==true {
            rejectedChoice=(autoInitial ? chosen.lowercased() : chosen,alternate.word)
        }
        // Snapshot eligible learning, but teach nothing until the host
        // acknowledges both the replacement and space in the same context.
        // A proxy can change identity, selection or text synchronously.
        var confirmedLiteral:String?
        if canLearn, !wasSwipe, let first=automatic, first.word==chosen,
           first.score>0, original.count>=3, !chosen.hasPrefix(original),
           !engine.isProtectedToken(original), !profile.hasRejection(original),
           !profile.value.pins.contains(original), Profile.validFix(original,chosen) {
            confirmedLiteral=original
        }
        let epoch=appearanceEpoch
        let committed=chosen+" "
        if chosen != original {
            guard cursor()==expected else {resetEditing();return}
            guard replaceSuffix(original,with:committed,at:expected) else {resetEditing();return}
        } else {
            guard documentID==expected.id else {resetEditing();return}
            inputProxy.insertText(" ")
        }
        guard connected,appearanceEpoch==epoch,documentID==expected.id else {resetEditing();return}
        let intended=CursorStamp(id:expected.id,before:expectedPrefix,after:expected.after).appending(committed)
        let confirmed=acknowledgedCursor(intended,suffix:committed,epoch:epoch)
        if canLearn,confirmed != nil {
            if let pair=rejectedChoice {reject(pair.0,pair.1)}
            if let literal=confirmedLiteral, let removed=profile.value.confirmChoice(literal,chosen) {
                syncRejection(removed)
            }
            if wasSwipe, chosen != original {profile.value.choseSwipe(original,chosen)}
            learn(chosen,prev:prev,explicit:true)
        }
        resetEditing(keepStrip:true)
        predictNext(confirmed != nil ? chosen:"")
    }

    private var resizeBar:UIStackView?
    private let grip=UIButton(type:.system)
    private var dragOrigin:CGFloat=0
    private var dragHeight:CGFloat=0
    private var landscapeResize:Bool {
        traitCollection.verticalSizeClass == .compact || (traitCollection.verticalSizeClass == .unspecified && view.bounds.width > 600)
    }

    private func beginResize() {
        closeDrawer()
        resetEditing()
        guard resizeBar==nil else {return}
        let bar=UIStackView()
        resizeBar=bar
        cachedToolPage=nil
        canvasView.isUserInteractionEnabled=false
        toolbarContainer.subviews.forEach { $0.removeFromSuperview() }
        bar.backgroundColor = .secondarySystemBackground
        bar.layer.cornerRadius=15
        bar.frame=toolbarContainer.bounds
        bar.autoresizingMask=[.flexibleWidth,.flexibleHeight]
        toolbarContainer.addSubview(bar)
        let cancel=UIButton(type:.system),done=UIButton(type:.system)
        cancel.setTitle("Cancel",for:.normal)
        done.setTitle("Done",for:.normal)
        cancel.addTarget(self,action:#selector(cancelResize),for:.touchUpInside)
        done.addTarget(self,action:#selector(saveResize),for:.touchUpInside)
        grip.titleLabel?.font = .monospacedDigitSystemFont(ofSize:14,weight:.semibold)
        grip.setImage(UIImage(systemName:"arrow.up.and.down"),for:.normal)
        grip.accessibilityHint="Drag up or down to adjust keyboard height"
        if grip.gestureRecognizers?.contains(where:{$0 is UIPanGestureRecognizer}) != true {
            let pan=UIPanGestureRecognizer(target:self,action:#selector(resizePan(_:)))
            pan.maximumNumberOfTouches=1
            grip.addGestureRecognizer(pan)
        }
        for button in [cancel,grip,done] {bar.addArrangedSubview(button)}
        cancel.widthAnchor.constraint(equalTo:bar.widthAnchor,multiplier:0.22).isActive=true
        done.widthAnchor.constraint(equalTo:cancel.widthAnchor).isActive=true
        updateResizeLabel()
    }

    private func updateResizeLabel() {
        grip.setTitle("  Drag · "+String(Int((heightConstraint?.constant ?? 0).rounded()))+" pt",for:.normal)
    }

    @objc private func resizePan(_ pan:UIPanGestureRecognizer) {
        guard let window=view.window,let screen=window.windowScene?.screen else {return}
        let y=screen.coordinateSpace.convert(pan.location(in:window),from:window).y
        switch pan.state {
        case .began:
            dragOrigin=y
            dragHeight=heightConstraint?.constant ?? activePreset.baseHeightPt
        case .changed,.ended:
            resize(to:dragHeight + dragOrigin - y)
        case .cancelled,.failed: resize(to:dragHeight)
        default:break
        }
    }
    func resize(to height:CGFloat) {
        guard resizeBar != nil else {return}
        let portrait=landscapeResize ? min(232,max(192,height))/0.78 : height
        fineHeightOffset=min(344,max(224,portrait.rounded()))-activePreset.baseHeightPt
        updateHeightConstraint()
        updateResizeLabel()
    }
    @objc func saveResize() {
        guard resizeBar != nil else {return}
        profile.value.fine=Double(fineHeightOffset)
        cancelResize()
    }
    @objc func cancelResize() {
        fineHeightOffset=profile.value.fine
        updateHeightConstraint()
        grip.removeFromSuperview()
        resizeBar?.removeFromSuperview()
        resizeBar=nil
        canvasView.isUserInteractionEnabled=true
        candidateButtons.removeAll()
        rebuildToolbar()
    }

    @objc private func feelControl() { canvasView.pulse() }
    @objc private func openFix() { openDrawer(.fix) }
    @objc private func openClipboardDrawer() {
        openDrawer(.clipboard)
    }
    @objc private func openTranslateDrawer() { openDrawer(.translate) }
    @objc private func toggleGlassEffect() { openDrawer(.settings) }
}
