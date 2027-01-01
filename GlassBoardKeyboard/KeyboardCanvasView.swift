import UIKit

public protocol KeyboardCanvasDelegate: AnyObject {
    func canvasDidTapKey(_ key: KeySpec)
    func canvasDidCommitSwipe(points: [CGPoint], durationMs: Double)
    func canvasDidCommitSwipe(points:[CGPoint],durationMs:Double,times:[Double],aspect:Float)
    func canvasDidLongPressKey(_ key: KeySpec, accent: String)
    func canvasDidRequestRepeatBackspace()
    func canvasDeleteDrag(_ count:Int, commit:Bool)
    func canvasCursorBegan()
    func canvasCursorMoved(columns:Int,lines:Int)
}

public extension KeyboardCanvasDelegate {
    func canvasDidCommitSwipe(points:[CGPoint],durationMs:Double,times:[Double],aspect:Float) {
        canvasDidCommitSwipe(points:points,durationMs:durationMs)
    }
}

// UIKit can recycle a finished touch while an earlier finger is still down.
// Only active fingers have identities. Completed slots retain their own action.
@MainActor final class TapSequence {
    private struct Slot {
        var finger: ObjectIdentifier?
        var action: (() -> Void)?
    }
    private var slots = [Slot]()
    private var head = 0
    private var draining = false
    func begin(_ id:ObjectIdentifier) {
        slots.append(Slot(finger:id,action:nil))
    }
    func finish(_ id:ObjectIdentifier, _ action:@escaping () -> Void = {}) {
        // Reentrant callbacks can append/finish new contacts or clear this
        // queue. Search only the unconsumed suffix, preserving first-match
        // behavior even if a released touch identity is recycled.
        guard let i=slots[head...].firstIndex(where:{$0.finger==id}) else { return }
        slots[i]=Slot(finger:nil,action:action)
        guard !draining else {return}
        draining=true
        defer {
            // One compaction per outer drain, not one per ordered release.
            // A callback may have cleared the queue and reset head.
            if head>0 {slots.removeFirst(head)}
            head=0
            draining=false
        }
        while head<slots.count,let next=slots[head].action {
            // Detach the action before calling out, preserving reentrancy.
            slots[head]=Slot(finger:nil,action:nil)
            head+=1
            next()
        }
    }
    func clear() { slots.removeAll();head=0 }
}

// Bind deferred touch actions to the host observed on touch-down. The
// appearance epoch catches an old keyboard presentation, while a nil UIKit
// document identifier is conservatively scoped to its current context revision.
enum CanvasFieldMode:Equatable {
    case prose, manualProse, literal, sensitive
    // A host may disable automatic correction without disabling deliberate
    // swipe input, explicit suggestions or normal language tools.
    var allowsLanguageActions:Bool {self == .prose || self == .manualProse}
    var allowsAutomaticCorrection:Bool {self == .prose}
}
struct CanvasInputScope: Equatable {
    let appearance: UInt64
    let document: UUID?
    let unknownRevision: Int?
    // The same UIKit document identity can change input traits without
    // changing its cursor. Old released actions must not follow that scope.
    let fieldMode:CanvasFieldMode
}

/// Raw multi-touch rollover UIView canvas for low-latency two-thumb bursts,
/// keypress popups clamped inside extension bounds, repeat backspace, and glide-swipe capture.
public final class KeyboardCanvasView: UIView, UIInputViewAudioFeedback {
    var options = Options() { didSet { setNeedsLayout() } }
    // Ephemeral position for this delivery only. Independent of opt-in heatmaps.
    private(set) var contact:CGPoint?
    // Only the unadjusted physical inter-row gap is evidence. Never record
    // it in touch learning, diagnostics, or persistent state.
    private(set) var gapSeamContact=false
    private static let seamBottomKeys: Set<String> = ["char_z","char_x","char_c","char_v","char_b","char_n","char_m"]
    // Ephemeral physical timing, never added to diagnostics or learning.
    private(set) var spaceContact:(startedAt:CFTimeInterval,durationMs:Double?)?
    var lastTap:TapPoint?
    var canClick=false
    public var enableInputClicksWhenVisible:Bool { canClick && options.click }

    private var leftKeys:Set<String>?
    private func learnedBias(_ key:KeySpec)->CGPoint {
        guard options.adapt, key.id.hasPrefix("char_") else {return .zero}
        if leftKeys==nil {leftKeys=Set(spec.keys(for:.letters).filter{$0.cx<0.5}.map{$0.id})}
        guard let left=leftKeys else {return .zero}
        return Metrics.shared.value.correction(for:key.id,left:key.cx<0.5,leftKeys:left)
    }
    func calibrated(_ point:CGPoint) -> KeySpec? {
        guard let key=keyAt(point:point) else {return nil}
        guard languageActionsAllowedForContact,page == .letters, options.adapt, key.id.hasPrefix("char_") else {return key}
        let r=key.rect(in:bounds)
        // Restrict adjustment to letter-to-letter edge hits. Punctuation
        // uses kind "char" for rendering, but must never become the
        // unintended target of a learned thumb offset.
        if r.insetBy(dx:r.width*0.14,dy:r.height*0.14).contains(point) {return key}
        let d=learnedBias(key)
        guard d != .zero, let candidate=keyAt(point:CGPoint(x:point.x-d.x*r.width,y:point.y-d.y*r.height)),
              candidate.id.hasPrefix("char_") else { return key }
        return candidate
    }
    func isGapSeamContact(_ key:KeySpec,at point:CGPoint)->Bool {
        guard languageActionsAllowedForContact,page == .letters,Self.seamBottomKeys.contains(key.id),
              bounds.contains(point),!key.rect(in:bounds).contains(point) else{return false}
        let keys=spec.keys(for:.letters)
        let bottom=keys.filter{Self.seamBottomKeys.contains($0.id)}.map{$0.rect(in:bounds).maxY}.max()
        guard let bottom,let space=keys.first(where:{$0.id=="space"})?.rect(in:bounds),
              point.x>space.minX,point.x<space.maxX,point.y>bottom,point.y<space.minY,
              !keys.contains(where:{$0.rect(in:bounds).contains(point)}),
              keyAt(point:point)?.id==key.id else{return false}
        return true
    }
    func deliver(_ key:KeySpec,at point:CGPoint,contactMs:Double?=nil,startedAt:CFTimeInterval?=nil) {
        gapSeamContact=isGapSeamContact(key,at:point)
        if key.id=="space" {spaceContact=(startedAt ?? CACurrentMediaTime(),contactMs)}
        let r=key.rect(in:bounds)
        if languageActionsAllowedForContact && options.adapt && page == .letters {
            lastTap=TapPoint(id:key.id,x:(point.x-r.midX)/max(1,r.width),y:(point.y-r.midY)/max(1,r.height))
        }
        if languageActionsAllowedForContact && page == .letters && key.kind == "char" {
            let bias=learnedBias(key)
            let x=(point.x-r.width*bias.x)/max(1,bounds.width)
            let y=(point.y-r.height*bias.y)/max(1,bounds.height)
            contact=CGPoint(x:min(1,max(0,x)),y:min(1,max(0,y)))
        }
        let mayRecord=diagnosticsAllowedForContact
        let flightScope=contactScope
        flightEvent(.delivered)
        delegate?.canvasDidTapKey(key)
        contact=nil
        gapSeamContact=false
        spaceContact=nil
        lastTap=nil
        if mayRecord,diagnosticsAllowedForContact,options.diagnostics, key.kind=="char",let contactMs {
            Metrics.shared.recordLatency(.contactDuration,ms:contactMs)
        }
        if contactScope==flightScope,let contactMs {flightLatency(.contactDuration,contactMs)}
    }
    public weak var delegate: KeyboardCanvasDelegate?
    // The controller exposes only an identity; no text is read on touch-down.
    // Standalone canvases without a provider retain their local behaviour.
    var inputScope: (() -> CanvasInputScope?)?
    // Accessibility snapshots must not seed a physical contact’s host identity.
    var accessibilityInputScope: (() -> CanvasInputScope?)?
    var inputScopeInvalidated: (() -> Void)?
    private var contactScope: CanvasInputScope?
    private var languageActionsAllowedForContact:Bool {
        contactScope.map{$0.fieldMode.allowsLanguageActions} ?? true
    }
    private var diagnosticsAllowedForContact:Bool {contactScope?.fieldMode != .sensitive}
    // Recorder closure receives only a transient scope to verify ownership;
    // payload accepts a typed event or duration, never a key, point or text.
    var flightRecorderEnabled:(()->Bool)?
    var flightRecorderLatency:((FlightRecorderAggregate.Stage,Double,CanvasInputScope)->Void)?
    var flightRecorderEvent:((FlightRecorderAggregate.Event,CanvasInputScope)->Void)?
    private func flightLatency(_ stage:FlightRecorderAggregate.Stage,_ ms:Double) {
        guard let scope=contactScope,scope.document != nil,scope.fieldMode.allowsLanguageActions else{return}
        flightRecorderLatency?(stage,ms,scope)
    }
    private func flightEvent(_ event:FlightRecorderAggregate.Event) {
        guard let scope=contactScope,scope.document != nil,scope.fieldMode.allowsLanguageActions else{return}
        flightRecorderEvent?(event,scope)
    }
    private var contactSerial: UInt64 = 0

    private func prepareContactScope() -> Bool {
        guard let provider=inputScope else {return true}
        let serial=contactSerial
        guard let current=provider(), serial==contactSerial else {
            if serial==contactSerial && contactScope != nil {invalidateContacts()}
            return false
        }
        if let previous=contactScope,previous != current {
            invalidateContacts()
            // A reset callback may synchronously change the host again.
            let freshSerial=contactSerial
            guard provider()==current,freshSerial==contactSerial else {return false}
        }
        contactScope=current
        return true
    }

    private func validateContactScope(_ serial:UInt64)->Bool {
        guard serial==contactSerial else {return false}
        guard let provider=inputScope else {return true}
        let current=provider()
        guard serial==contactSerial else {return false}
        guard let expected=contactScope,current==expected else {
            invalidateContacts()
            return false
        }
        return true
    }

    private func invalidateContacts() {
        clearContactState()
        refreshFeedback()
        inputScopeInvalidated?()
    }

    // Check at *delivery*, not merely at finger-up: earlier ordered actions
    // can synchronously move UIKit to another document before this slot runs.
    private func finishOrdered(_ id:ObjectIdentifier,_ action:@escaping (KeyboardCanvasView)->Void) {
        let serial=contactSerial
        sequence.finish(id) { [weak self] in
            guard let self,self.validateContactScope(serial) else {return}
            action(self)
        }
    }

    public var page: KeyboardPage = .letters { didSet { if oldValue != page { accessibilityLayoutSerial &+= 1; setNeedsLayout() } } }
    public var swipeEnabled = true
    var hapticStrength: CGFloat = 0.6 {
        didSet { if oldValue != hapticStrength { prepareImpact() } }
    }
    private var impact: UIImpactFeedbackGenerator?
    static func impactStyle(_ strength:CGFloat) -> UIImpactFeedbackGenerator.FeedbackStyle? {
        guard strength > 0 else { return nil }
        if strength < 0.4 { return .light }
        return strength < 0.8 ? .medium : .heavy
    }
    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { suspendFeedback() }
        else { resumeFeedback() }
    }
    private var suspended=false
    private var lastPulse:CFTimeInterval?
    #if DEBUG
    var testImpact:UIImpactFeedbackGenerator? { impact }
    #endif
    func suspendFeedback() {
        suspended=true
        impact=nil
        lastPulse=nil
        releaseGlassPlane()
        clearContactState()
        refreshFeedback()
        feedback.layer.contents=nil
        layer.contents=nil
    }

    private func clearContactState() {
        contactSerial &+= 1
        contactScope=nil
        spaceHold?.invalidate()
        spaceHold=nil
        edgeTimer?.invalidate()
        edgeTimer=nil
        edgeDirection=0
        if let id = cursorTouch { endSpace(id) }
        stopBackspaceRepeat()
        draggedDelete=nil
        repeatedDelete.removeAll()
        previousDown = nil
        activeTouches.removeAll()
        rollover.clear()
        sequence.clear()
        popupKey = nil
        swipeTrail.removeAll()
        trailTimes.removeAll()
    }
    func resumeFeedback() {
        if suspended { suspended=false; setNeedsLayout(); setNeedsDisplay() }
        lastPulse=nil
        prepareImpact()
    }
    private func prepareImpact() {
        guard !suspended, window != nil, let style = Self.impactStyle(hapticStrength) else {
            impact = nil
            return
        }
        impact = UIImpactFeedbackGenerator(style:style,view:self)
        impact?.prepare()
    }
    func pulse() {
        guard hapticStrength > 0 else { return }
        let now=CACurrentMediaTime()
        if impact == nil { prepareImpact() }
        else if lastPulse.map({now-$0>2}) == true { impact?.prepare() }
        lastPulse=now
        impact?.impactOccurred(intensity:hapticStrength)
        impact?.prepare()
    }

    private var draggedDelete:ObjectIdentifier?
    private var repeatedDelete=Set<ObjectIdentifier>()
    func flick(_ key:KeySpec,dx:CGFloat,dy:CGFloat,ms:Double,burst:Bool)->String? {
        guard options.flickSymbols==true,!burst,page == .letters,key.kind=="char",
              (60...175).contains(ms),dy>bounds.height*0.098,dy<bounds.height*0.23,
              abs(dx)<bounds.width*0.033 else {return nil}
        return Options.symbols[key.label]
    }
    private var previousDown: TimeInterval?
    func beginsInBurst(at now:TimeInterval) -> Bool {
        defer { previousDown=now }
        guard let prior=previousDown else {return false}
        return now >= prior && now-prior < TouchRollover<ObjectIdentifier>.rapidWindow
    }

    // Both flick and glide reject contacts shorter than 60ms; long holds
    // also cannot qualify. Avoid coalesced-path allocation for these taps.
    static func literalBeforeGestureWindow(_ durationMs:Double)->Bool {
        durationMs.isFinite && durationMs>=0 && durationMs<60
    }
    // The live trail and the final commit share one intent gate. A fast
    // rollover always belongs to its original key. No timer delays tap-up.
    func isSwipe(_ points:[CGPoint], durationMs:Double, multi:Bool, key:KeySpec,
                 burst:Bool=false) -> Bool {
        guard languageActionsAllowedForContact,swipeEnabled, page == .letters, key.id.hasPrefix("char_"), !multi,
              durationMs >= 65, points.count >= 3,
              let origin=points.first else {return false}
        func distance(_ a:CGPoint,_ b:CGPoint) -> CGFloat {
            hypot((a.x-b.x)*10,(a.y-b.y)*6.1)
        }
        var reach:CGFloat=0
        var returnDistance:CGFloat=0
        var travel:CGFloat=0
        var longest:CGFloat=0
        var distinct=1
        var last=origin
        for point in points.dropFirst() {
            // Ignore sensor noise and repeated touch-up coordinates.
            let step=distance(point,last)
            guard step>0.055 else {continue}
            travel+=step
            longest=max(longest,step)
            distinct+=1
            last=point
            let offset=distance(point,origin)
            reach=max(reach,offset)
            returnDistance=max(returnDistance,reach-offset)
        }
        guard distinct >= 3, travel.isFinite else {return false}
        // A brief glide needs several samples across keys or a deliberate
        // bend. Ignore touch-up jumps and near-stationary thumb rolls.
        let bend = travel - distance(origin,last)
        let loop = reach >= 0.87 && returnDistance >= 0.66 && bend >= 1.12
        let sampled = distinct >= 5 && longest <= travel*0.58
        let sweep = reach >= (burst ? 2.65 : 2.30)
        let curved = reach >= 1.35 && bend >= 0.85 && travel >= 2.5
        // Reject a single late jump even when noise produced many points.
        if burst && durationMs<150 && longest>travel*0.56 {return false}
        let sparse = distinct==4 && longest<=travel*0.50 && reach>=3.1 && travel>=3.4
        let quick = sparse || (sampled && (sweep || curved || (loop && durationMs >= 95)))
        let deliberate = durationMs >= (burst ? 155 : 110) &&
            (reach >= (burst ? 1.90 : 1.55) || loop) && longest <= travel*0.75
        let adjacent = !burst && durationMs >= 175 && reach >= 0.88 && sampled && distance(origin,last)>=0.82
        guard quick || deliberate || adjacent else {return false}
        // Never override multi-touch, deliberate loops, or sparse short-word rules.
        if burst && sampled && !loop && durationMs<175 && reach<3.4 &&
            GlideIntent.score(durationMs,Double(reach),Double(travel),Double(longest/travel)) < -1.7 {
            return false
        }
        let letters=spec.keys(for:.letters).filter { $0.id.hasPrefix("char_") && $0.id != key.id }
        return points.contains { p in
            letters.contains { distance(p,CGPoint(x:$0.cx,y:$0.cy)) < 0.56 }
        }
    }

    // Keep overlap arbitration independent of the visual swipe trail.
    private var rollover = TouchRollover<ObjectIdentifier>()
    private let sequence = TapSequence()
    // VoiceOver and other assistive technologies can retain an element
    // while the keyboard changes page, input traits, or document. A held
    // accessibility element is an explicit action for its spoken key, not
    // authority to type a stale key into a new surface.
    private var accessibilityLayoutSerial:UInt64=0
    private struct AccessibilitySnapshot {
        let layout:UInt64
        let contacts:UInt64
        let page:KeyboardPage
        let shift:Int
        let returnType:UIReturnKeyType
        let scoped:Bool
        let scope:CanvasInputScope?
    }

    private func accessibilitySnapshot()->AccessibilitySnapshot {
        let provider=accessibilityInputScope ?? inputScope
        return AccessibilitySnapshot(layout:accessibilityLayoutSerial,contacts:contactSerial,
                                     page:page,shift:shiftState,returnType:returnKeyType,
                                     scoped:provider != nil,scope:provider?())
    }

    private func permitsAccessibility(_ snapshot:AccessibilitySnapshot,key:KeySpec)->Bool {
        guard !suspended,isUserInteractionEnabled,!isHidden,
              snapshot.layout==accessibilityLayoutSerial,snapshot.contacts==contactSerial,
              snapshot.page==page,snapshot.shift==shiftState,snapshot.returnType==returnKeyType,
              spec.keys(for:page).contains(key),delegate != nil else {return false}
        let provider=accessibilityInputScope ?? inputScope
        if snapshot.scoped {
            guard let expected=snapshot.scope,let provider,provider()==expected,
                  snapshot.layout==accessibilityLayoutSerial,snapshot.contacts==contactSerial,
                  snapshot.page==page,snapshot.shift==shiftState,snapshot.returnType==returnKeyType,
                  !suspended,isUserInteractionEnabled,!isHidden,delegate != nil else {return false}
        } else if provider != nil {return false}
        return true
    }

    private func activateAccessible(_ key:KeySpec,snapshot:AccessibilitySnapshot,alternate:String?=nil)->Bool {
        guard permitsAccessibility(snapshot,key:key) else {setNeedsLayout();return false}
        pulse()
        // Feedback or a host identity read can synchronously change the
        // surface. Revalidate before delivering either key or custom action.
        guard permitsAccessibility(snapshot,key:key),let delegate else {setNeedsLayout();return false}
        if let alternate {delegate.canvasDidLongPressKey(key,accent:alternate)}
        else {delegate.canvasDidTapKey(key)}
        return true
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width >= 60, bounds.height >= 48, bounds.width.isFinite, bounds.height.isFinite else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layoutCaps()
        CATransaction.commit()
        // Layout-only frame refreshes keep the spoken meaning valid. Only
        // semantic page/shift/return/layout transitions invalidate it.
        let snapshot=accessibilitySnapshot()
        accessibilityElements = spec.keys(for:page).map { key in
            let item = AccessibleKey(accessibilityContainer:self)
            item.accessibilityTraits = .keyboardKey
            let names = ["space":"Space","backspace":"Delete","shift":"Shift","return_action":returnKeyType == .search ? "Search":"Return","mode_numpad":"Number pad","mode_emoji":"Emoji","mode_symbols2":"More symbols"]
            item.accessibilityLabel = names[key.id] ?? displayLabel(for:key)
            item.accessibilityFrameInContainerSpace = key.rect(in:bounds)
            item.activate = { [weak self] in self?.activateAccessible(key,snapshot:snapshot) ?? false }
            let alternatives=Options.quickHolds[key.label].map{[$0]} ?? Options.quoteHolds[key.label] ?? (key.label=="." ? Options.periodHolds:[])
            if !alternatives.isEmpty {
                item.accessibilityCustomActions=alternatives.map { alternate in
                    UIAccessibilityCustomAction(name:"Type "+alternate,actionHandler:{ [weak self] _ in
                        self?.activateAccessible(key,snapshot:snapshot,alternate:alternate) ?? false
                    })
                }
            }
            return item
        }
    }
    public var shiftState: Int = 0 { didSet { if oldValue != shiftState { accessibilityLayoutSerial &+= 1; setNeedsLayout() } } } // 0=lower, 1=shift, 2=caps
    public var returnKeyType: UIReturnKeyType = .default { didSet { if oldValue != returnKeyType { accessibilityLayoutSerial &+= 1; setNeedsLayout() } } }
    var theme: KeyboardTheme = .graphite { didSet { if oldValue != theme { setNeedsLayout() } } }
    var glassStrength: Double = 0.7 { didSet { if oldValue != glassStrength { setNeedsLayout() } } }

    private var spec: LayoutSpec { didSet { leftKeys=nil; setNeedsLayout() } }
    func updateLayout(_ spec: LayoutSpec) { accessibilityLayoutSerial &+= 1; self.spec = spec }
    private var activeTouches: [ObjectIdentifier: (key: KeySpec, start: CGPoint, startTime: CFTimeInterval, path: [CGPoint], times:[Double], burst:Bool)] = [:]
    private var backspaceTimer: Timer?
    private var swipeTrail: [CGPoint] = []
    private var trailTimes=[Double]()
    private var popupKey: KeySpec?

    private static let accentMap: [String: [String]] = [
        "a": ["à", "á", "â", "ä", "ā"],
        "e": ["è", "é", "ê", "ë"],
        "i": ["ì", "í", "î", "ï"],
        "o": ["ò", "ó", "ô", "ö"],
        "u": ["ù", "ú", "û", "ü"],
        "n": ["ñ"],
        ".": Options.periodHolds,
        "-": ["–", "—", "_"],
        "₹": ["$", "€", "£"]
    ]

    public init(spec: LayoutSpec) {
        self.spec = spec
        super.init(frame: .zero)
        layer.drawsAsynchronously=false
        layer.shouldRasterize=false
        contentMode = .redraw
        layer.addSublayer(pressOverlay)
        addSubview(feedback)
        feedback.owner = self
        feedback.isHidden=true
        feedback.isOpaque = false
        feedback.backgroundColor = .clear
        feedback.isUserInteractionEnabled = false
        feedback.contentMode = .redraw
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    public func keyAt(point: CGPoint) -> KeySpec? {
        guard bounds.contains(point), point.y >= bounds.height*spec.toolbarHeightRatio else { return nil }
        let keys = spec.keys(for: page)
        if let exact = keys.first(where: { $0.rect(in: bounds).contains(point) }) {
            return exact
        }
        // Nearest key within tight gap margin so inter-key taps never drop
        var best: (KeySpec, CGFloat)?
        for k in keys {
            let r = k.rect(in: bounds)
            let dx = max(r.minX - point.x, 0, point.x - r.maxX)
            let dy = max(r.minY - point.y, 0, point.y - r.maxY)
            let d = hypot(dx, dy)
            if d < 14.0, (best == nil || d < best!.1) {
                best = (k, d)
            }
        }
        return best?.0
    }

    // Keep the space touch in rollover order until the hold wins or the tap ends.
    private var spaceHold: Timer?
    private var cursorTouch: ObjectIdentifier?
    private var cursorAnchor = CGPoint.zero
    private var edgeTimer: Timer?
    private var edgeDirection = 0

    #if DEBUG
    func simulateSpaceDown(_ id:ObjectIdentifier,at point:CGPoint,key:KeySpec) {
        guard prepareContactScope() else {return}
        activeTouches[id] = (key,point,0,[],[],false)
        armSpace(id,at:point)
    }

    // Expose the same contact-order and release gate to hosted tests without
    // fabricating a private UIKit UITouch. No production bypass is compiled.
    func simulateContactDown(_ id:ObjectIdentifier,key:KeySpec,at point:CGPoint,timestamp:Double) {
        guard prepareContactScope() else {return}
        beginContact(id,key:key,at:point,timestamp:timestamp)
    }
    func simulateContactUp(_ id:ObjectIdentifier,durationMs:Double=50) {
        guard let entry=activeTouches.removeValue(forKey:id) else {return}
        let multi=rollover.finish(id)
        if entry.key.id=="backspace" {
            finishBackspace(id,key:entry.key,multi:multi,count:0)
        } else if entry.key.id=="space",endSpace(id) {
            sequence.finish(id)
        } else {
            finishLiteral(id,key:entry.key,point:entry.start,durationMs:durationMs,startedAt:entry.startTime,releasedAt:nil)
        }
    }
    func simulateContactCancellation(_ id:ObjectIdentifier) {_=cancelContact(id)}
    func simulateRepeat(_ id:ObjectIdentifier) {repeatBackspace(id,serial:contactSerial)}
    #endif

    private func armSpace(_ id:ObjectIdentifier,at point:CGPoint) {
        guard options.trackpad else { return }
        spaceHold?.invalidate()
        cursorAnchor = point
        let serial=contactSerial
        let timer = Timer(timeInterval:max(0.22,options.hold-0.1),repeats:false) { [weak self] _ in
            guard let self, self.activeTouches.count == 1,
                  self.activeTouches[id]?.key.id == "space", !self.rollover.contains(id),
                  self.validateContactScope(serial) else { return }
            self.beginCursor(id)
        }
        spaceHold = timer
        RunLoop.main.add(timer,forMode:.common)
    }

    private func beginCursor(_ id:ObjectIdentifier) {
        cursorTouch = id
        delegate?.canvasCursorBegan()
        pulse()
        popupKey = nil
        swipeTrail.removeAll()
        for cap in caps { cap.alpha = 0.18 }
        pressOverlay.isHidden=true
        setNeedsDisplay()
        refreshOverlay()
    }

    func dragCursor(to p:CGPoint) {
        guard cursorTouch != nil, p.x.isFinite, p.y.isFinite,
              abs(p.x-cursorAnchor.x)<10000, abs(p.y-cursorAnchor.y)<10000,
              validateContactScope(contactSerial) else { return }
        let pitch=CGFloat(max(3,min(14,options.cursorStep ?? 6)))
        let dx = Int((p.x-cursorAnchor.x)/pitch)
        let dy = Int((p.y-cursorAnchor.y)/20)
        if dx != 0 || dy != 0 {
            cursorAnchor.x += CGFloat(dx)*pitch
            cursorAnchor.y += CGFloat(dy)*20
            delegate?.canvasCursorMoved(columns:dx,lines:dy)
        }
        guard cursorTouch != nil, !suspended else {return}
        let edge = p.x <= 12 ? -1 : (p.x >= bounds.width-12 ? 1 : 0)
        if edge != edgeDirection {
            edgeTimer?.invalidate()
            edgeDirection = edge
            if edge != 0 {
                let serial=contactSerial
                let timer = Timer(timeInterval:0.09,repeats:true) { [weak self] _ in
                    guard let self, self.cursorTouch != nil,self.validateContactScope(serial) else { return }
                    self.delegate?.canvasCursorMoved(columns:self.edgeDirection,lines:0)
                }
                timer.fireDate = Date().addingTimeInterval(0.25)
                edgeTimer = timer
                RunLoop.main.add(timer,forMode:.common)
            }
        }
    }

    @discardableResult func endSpace(_ id:ObjectIdentifier) -> Bool {
        spaceHold?.invalidate()
        spaceHold = nil
        guard cursorTouch == id else { return false }
        cursorTouch = nil
        edgeTimer?.invalidate()
        edgeTimer = nil
        edgeDirection = 0
        for cap in caps { cap.alpha = 1 }
        setNeedsDisplay()
        refreshOverlay()
        return true
    }

    // MARK: - Multi-Touch Rollover Handling
    private func beginContact(_ id:ObjectIdentifier,key:KeySpec,at pt:CGPoint,timestamp:Double) {
        guard cursorTouch == nil, activeTouches[id]==nil else {return}
        let norm = CGPoint(x:pt.x/max(bounds.width,1),y:pt.y/max(bounds.height,1))
        activeTouches[id] = (key,pt,timestamp,[norm],[0],beginsInBurst(at:timestamp))
        flightEvent(.contact)
        if enableInputClicksWhenVisible { UIDevice.current.playInputClick() }
        pulse()
        sequence.begin(id)
        if activeTouches.count > 1 {
            let glideStart=rollover.establishedGlide.flatMap { activeTouches[$0]?.startTime }
            if rollover.beginOverlap(activeTouches.keys,establishedStart:glideStart,at:timestamp),
               options.diagnostics,diagnosticsAllowedForContact {
                let metrics=Metrics.shared
                metrics.value.guardedRollovers=min(999_999,max(0,metrics.value.guardedRollovers ?? 0))+1
                metrics.schedule()
            }
            swipeTrail.removeAll()
            trailTimes.removeAll()
            spaceHold?.invalidate()
            stopBackspaceRepeat()
            if draggedDelete != nil {
                // Keep the drag's identity until release, but remove the
                // stale preview as soon as an overlap disarms the edit.
                delegate?.canvasDeleteDrag(0,commit:true)
            }
        } else if key.id=="space" {armSpace(id,at:pt)}
        popupKey=(key.kind=="char" || key.kind=="digit" || key.kind=="symbol") ? key:nil
        if key.id=="backspace" {
            // The repeat belongs to the finger that fired it, not the most
            // recent backspace down. Overlap disarms repeats and word drags.
            if !rollover.contains(id) {
                delegate?.canvasDeleteDrag(-1,commit:false)
                if activeTouches[id] != nil {startBackspaceRepeat(id)}
            }
        }
    }

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let began=(options.diagnostics || flightRecorderEnabled?()==true) ? CACurrentMediaTime():nil
        guard prepareContactScope() else {return}
        let serial=contactSerial
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            guard contactSerial==serial else {break}
            guard cursorTouch == nil else { continue }
            let pt = touch.location(in: self)
            // At the outer margin trust the actual edge hit over learned drift.
            let edge=pt.x<4 || pt.x>bounds.width-4
            guard let key = (edge ? keyAt(point:pt):calibrated(pt)) else {continue}
            beginContact(ObjectIdentifier(touch),key:key,at:pt,timestamp:touch.timestamp)
        }
        refreshFeedback()
        if let began {
            let ms=(CACurrentMediaTime()-began)*1000
            if options.diagnostics && diagnosticsAllowedForContact {Metrics.shared.recordLatency(.feedback,ms:ms)}
            flightLatency(.downHandling,ms)
        }
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let id = ObjectIdentifier(touch)
            guard var entry = activeTouches[id] else { continue }
            if entry.key.id == "space" {
                let p = touch.location(in:self)
                if cursorTouch == id { dragCursor(to:p) }
                else { cursorAnchor = p }
                continue
            }
            if entry.key.id=="backspace" {
                let dx=entry.start.x-touch.location(in:self).x
                if contactScope?.fieldMode != .sensitive,options.deleteDrag != false,!repeatedDelete.contains(id),!rollover.contains(id),
                   dx>=28 || draggedDelete==id {
                    guard validateContactScope(contactSerial) else {continue}
                    draggedDelete=id
                    stopBackspaceRepeat()
                    delegate?.canvasDeleteDrag(min(8,max(0,Int(dx/28))),commit:false)
                }
                continue
            }
            // An overlapping tap can never become a glide, even if the
            // other finger lifts first. Avoid allocating/retaining its unused
            // coalesced path. Digits and symbols never go through swipe decode.
            guard languageActionsAllowedForContact,!rollover.contains(id), swipeEnabled, page == .letters,
                  entry.key.id.hasPrefix("char_") else { continue }
            let samples = event?.coalescedTouches(for:touch) ?? [touch]
            for sample in samples {
                let pt = sample.location(in:self)
                let norm = CGPoint(x:pt.x/max(bounds.width,1),y:pt.y/max(bounds.height,1))
                if entry.path.count >= 384 {
                    entry.times = stride(from:0,to:entry.times.count,by:2).map { entry.times[$0] }
                    entry.path = stride(from:0,to:entry.path.count,by:2).map { entry.path[$0] }
                }
                let ms=(sample.timestamp-entry.startTime)*1000
                if norm != entry.path.last && ms >= (entry.times.last ?? 0) {
                    entry.path.append(norm)
                    entry.times.append(ms)
                }
            }
            if !rollover.contains(id), swipeEnabled, page == .letters, entry.key.id.hasPrefix("char_") {
                if !swipeTrail.isEmpty {
                    if swipeTrail.count != trailTimes.count {swipeTrail.removeAll();trailTimes.removeAll()}
                    if swipeTrail.count >= 128 { swipeTrail.removeFirst(32); trailTimes.removeFirst(32) }
                    swipeTrail.append(touch.location(in:self))
                    trailTimes.append((touch.timestamp-entry.startTime)*1000)
                } else if isSwipe(entry.path,durationMs:(touch.timestamp-entry.startTime)*1000,
                                  multi:false,key:entry.key,burst:entry.burst) {
                    popupKey=nil
                    rollover.establish(id)
                    trailTimes=Array(entry.times.suffix(128))
                    swipeTrail=entry.path.suffix(128).map { CGPoint(x:$0.x*bounds.width,y:$0.y*bounds.height) }
                }
            }
            activeTouches[id] = entry
        }
        if !swipeTrail.isEmpty {refreshOverlay()}
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let releasedAt=(options.diagnostics || flightRecorderEnabled?()==true) ? CACurrentMediaTime():nil
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let id = ObjectIdentifier(touch)
            guard let entry = activeTouches.removeValue(forKey: id) else { continue }
            let multi = rollover.finish(id)
            if entry.key.id == "space" {
                if cursorTouch == id { dragCursor(to:touch.location(in:self)) }
                if endSpace(id) {
                    sequence.finish(id)
                    continue
                }
            }
            if entry.key.id == "backspace" {
                let count=min(8,max(0,Int((entry.start.x-touch.location(in:self).x)/28)))
                finishBackspace(id,key:entry.key,multi:multi,count:count)
                continue
            }
            let durationMs = (touch.timestamp - entry.startTime) * 1000.0
            if multi || Self.literalBeforeGestureWindow(durationMs) {
                // Rollover arbitration or the existing minimum gesture
                // durations exclude swipe, flick and hold. Deliver the original key on release
                // in the same touch-down order, with no path copying.
                finishLiteral(id,key:entry.key,point:entry.start,durationMs:durationMs,startedAt:entry.startTime,releasedAt:releasedAt)
                continue
            }
            let endPt = touch.location(in: self)
            let moved = hypot(endPt.x - entry.start.x, endPt.y - entry.start.y)

            let end = CGPoint(x:endPt.x/max(bounds.width,1),y:endPt.y/max(bounds.height,1))
            var samples=entry.path, elapsed=entry.times
            if !multi,entry.key.id.hasPrefix("char_"),let tail=event?.coalescedTouches(for:touch) {
                for sample in tail where sample.timestamp < touch.timestamp && samples.count<384 {
                    let pt=sample.location(in:self)
                    let norm=CGPoint(x:pt.x/max(bounds.width,1),y:pt.y/max(bounds.height,1))
                    let ms=(sample.timestamp-entry.startTime)*1000
                    if samples.last != norm && ms >= (elapsed.last ?? 0) {
                        samples.append(norm)
                        elapsed.append(ms)
                    }
                }
            }
            if samples.last != end {samples.append(end);elapsed.append(durationMs)}
            let times=elapsed
            let aspect=Float(bounds.height/max(1,bounds.width))
            let path=samples
            finishOrdered(id) { canvas in
                if let releasedAt {
                    let ms=(CACurrentMediaTime()-releasedAt)*1000
                    if canvas.options.diagnostics && canvas.diagnosticsAllowedForContact {Metrics.shared.recordLatency(.orderedRelease,ms:ms)}
                    canvas.flightLatency(.orderedRelease,ms)
                }
                if canvas.isSwipe(path,durationMs:durationMs,multi:multi,key:entry.key,burst:entry.burst) {
                    canvas.delegate?.canvasDidCommitSwipe(points:path,durationMs:durationMs,times:times,aspect:aspect)
                } else if !multi,let symbol=canvas.flick(entry.key,dx:endPt.x-entry.start.x,dy:endPt.y-entry.start.y,ms:durationMs,burst:entry.burst) {
                    canvas.delegate?.canvasDidLongPressKey(entry.key,accent:symbol)
                } else if durationMs >= canvas.options.hold*1000, moved < 18, !multi {
                    if entry.key.id == "mode_emoji" {
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:"")
                    } else if canvas.options.alternate, let symbol=Options.symbols[entry.key.label] {
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:symbol)
                    } else if let alternate=Options.quickHolds[entry.key.label] {
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:alternate)
                    } else if entry.key.label==".",let period=Options.periodAlternate(heldMilliseconds:durationMs,thresholdSeconds:canvas.options.hold) {
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:period)
                    } else if let quote=Options.quoteAlternate(entry.key.label,heldMilliseconds:durationMs,thresholdSeconds:canvas.options.hold) {
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:quote)
                    } else if let choices=Self.accentMap[entry.key.label] {
                        let index=min(choices.count-1,Int((durationMs-canvas.options.hold*1000)/280))
                        canvas.delegate?.canvasDidLongPressKey(entry.key,accent:choices[index])
                    } else { canvas.deliver(entry.key,at:entry.start,contactMs:durationMs,startedAt:entry.startTime) }
                } else { canvas.deliver(entry.key,at:entry.start,contactMs:durationMs,startedAt:entry.startTime) }
            }
        }
        swipeTrail.removeAll()
        popupKey = nil
        refreshFeedback()
    }

    private func finishLiteral(_ id:ObjectIdentifier,key:KeySpec,point:CGPoint,durationMs:Double,startedAt:CFTimeInterval,releasedAt:CFTimeInterval?) {
        finishOrdered(id) { canvas in
            if let releasedAt {
                let ms=(CACurrentMediaTime()-releasedAt)*1000
                if canvas.options.diagnostics && canvas.diagnosticsAllowedForContact {Metrics.shared.recordLatency(.orderedRelease,ms:ms)}
                canvas.flightLatency(.orderedRelease,ms)
            }
            canvas.deliver(key,at:point,contactMs:durationMs,startedAt:startedAt)
        }
    }

    private func finishBackspace(_ id:ObjectIdentifier,key:KeySpec,multi:Bool,count:Int) {
        stopBackspaceRepeat()
        let drag=draggedDelete==id
        let repeated=repeatedDelete.remove(id) != nil
        if drag {draggedDelete=nil}
        finishOrdered(id) { canvas in
            if drag {canvas.delegate?.canvasDeleteDrag(multi ? 0 : count,commit:true)}
            else if !repeated {canvas.delegate?.canvasDidTapKey(key)}
        }
    }

    @discardableResult
    private func cancelContact(_ id:ObjectIdentifier)->Bool {
        // A UIKit cancellation for an already invalidated touch must not
        // stop the new field's repeat timer or clear its cursor gesture.
        guard let entry=activeTouches.removeValue(forKey:id) else {return false}
        if entry.key.id=="space" {endSpace(id)}
        if entry.key.id=="backspace" {
            if draggedDelete==id {draggedDelete=nil}
            if validateContactScope(contactSerial) {delegate?.canvasDeleteDrag(0,commit:true)}
            repeatedDelete.remove(id)
            stopBackspaceRepeat()
        }
        _=rollover.finish(id)
        sequence.finish(id)
        return true
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        var changed=false
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            if cancelContact(ObjectIdentifier(touch)) {changed=true;flightEvent(.rejectedOrCancelled)}
        }
        guard changed else {return}
        swipeTrail.removeAll()
        popupKey=nil
        refreshFeedback()
    }

    private func repeatBackspace(_ id:ObjectIdentifier,serial:UInt64) {
        guard activeTouches.count==1,activeTouches[id]?.key.id=="backspace",
              !rollover.contains(id),validateContactScope(serial) else {return}
        repeatedDelete.insert(id)
        delegate?.canvasDidRequestRepeatBackspace()
    }

    private func startBackspaceRepeat(_ id:ObjectIdentifier) {
        stopBackspaceRepeat()
        let serial=contactSerial
        backspaceTimer = Timer.scheduledTimer(withTimeInterval:0.085,repeats:true) { [weak self] _ in
            self?.repeatBackspace(id,serial:serial)
        }
        backspaceTimer?.fireDate=Date().addingTimeInterval(0.42)
    }

    private func stopBackspaceRepeat() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
    }

    // The extension can receive a temporary screen-sized frame before iOS
    // settles on keyboard height. Never stretch one cached image of the keys.
    private var caps: [KeycapView] = []
    private let feedback = FeedbackOverlay()

    // GlassSurfaceBackdrop in the controller is the only glass surface.
    private let pressOverlay = CAShapeLayer()
    var usesSystemGlass:Bool { false }
    func releaseGlassPlane() {
        pressOverlay.isHidden=true
        setNeedsDisplay()
    }

    var finish:Finish = .frosted {didSet {if oldValue != finish { setNeedsDisplay() }}}
    private func backdrop(_ ctx:CGContext) {
        let enabled=theme.isGlass && !UIAccessibility.isReduceTransparencyEnabled && !UIAccessibility.isDarkerSystemColorsEnabled
        let amount:CGFloat=enabled ? max(0,min(1,CGFloat(glassStrength))) : 0
        ctx.saveGState()
        defer {ctx.restoreGState()}
        ctx.setFillColor(theme.base.withAlphaComponent(1 - (finish == .clear ? 0.72 : 0.55)*amount).cgColor)
        ctx.fill(bounds)
        guard amount>0 else {return}
        let space=CGColorSpaceCreateDeviceRGB()
        func glow(_ color:UIColor,_ alpha:CGFloat,_ x:CGFloat,_ y:CGFloat,_ radius:CGFloat) {
            let colors=[color.withAlphaComponent(amount*alpha).cgColor,color.withAlphaComponent(0).cgColor]
            let point=CGPoint(x:bounds.width*x,y:bounds.height*y)
            if let gradient=CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil) {
                ctx.drawRadialGradient(gradient,startCenter:point,startRadius:0,endCenter:point,endRadius:radius,options:[])
            }
        }
        glow(theme.accent,theme.isLight ? 0.56 : 0.49,0.95,0.92,234)
        glow(.systemIndigo,theme.isLight ? 0.26 : 0.29,0.08,0.02,193)
        let white=UIColor.white
        let clear=white.withAlphaComponent(0).cgColor
        let colors=[clear,white.withAlphaComponent(amount*(theme.isLight ? 0.44 : 0.09)).cgColor,clear]
        if let g=CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil) {
            ctx.drawLinearGradient(g,start:.zero,end:CGPoint(x:bounds.maxX,y:bounds.maxY),options:[])
        }
        ctx.setFillColor(theme.base.withAlphaComponent(amount*(theme.isLight ? 0.09 : 0.30)).cgColor)
        ctx.fill(bounds)
    }

    public override func draw(_ rect:CGRect) {
        guard !suspended,let ctx=UIGraphicsGetCurrentContext() else {return}
        backdrop(ctx)
        for cap in caps where !cap.isHidden { cap.drawPill(in:ctx) }
    }
    private func layoutCaps() {
        let keys = spec.keys(for:page)
        let palette = KeycapPalette.resolved(theme:theme,strength:glassStrength)
        while caps.count < keys.count {
            let cap = KeycapView(frame:.zero)
            caps.append(cap)
            insertSubview(cap,belowSubview:feedback)
        }
        UIView.performWithoutAnimation {
            for (index,cap) in caps.enumerated() {
                cap.isHidden = index >= keys.count
                guard index < keys.count else { continue }
                let k = keys[index]
                cap.frame = k.rect(in:bounds)
                let shine = theme.isGlass && !UIAccessibility.isReduceTransparencyEnabled && !UIAccessibility.isDarkerSystemColorsEnabled
                cap.options=options
                cap.finish(amount:shine ? CGFloat(glassStrength) : 0,light:theme.isLight)
                cap.configure(k,display:displayLabel(for:k),shift:shiftState,palette:palette)
            }
            setNeedsDisplay()
            feedback.frame = bounds
            refreshFeedback()
        }
    }

    private func refreshFeedback() {
        let active=activeTouches.values.max { $0.startTime < $1.startTime }?.key.id
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        pressOverlay.isHidden=true
        for cap in caps where !cap.isHidden {
            cap.pressed = cap.keyID == active
            if cap.pressed && cap.alpha == 1 && !suspended {
                pressOverlay.frame=cap.frame
                // Reuse the path cached during layout; never rebuild artwork
                // or move a hit target while a finger is down.
                pressOverlay.path=cap.feedbackPath
                pressOverlay.fillColor=cap.highlight.cgColor
                pressOverlay.isHidden=cap.feedbackPath == nil
            }
        }
        CATransaction.commit()
        refreshOverlay()
    }

    private func refreshOverlay() {
        let show = !suspended && (cursorTouch != nil || (options.popup && popupKey != nil) ||
            (options.trail && swipeTrail.count>1))
        feedback.isHidden = !show
        if show { feedback.setNeedsDisplay() }
    }

    fileprivate func drawFeedback() {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let palette = KeycapPalette.resolved(theme:theme,strength:glassStrength)
        if cursorTouch != nil {
            let hint = "✥  Drag in any direction" as NSString
            let attrs:[NSAttributedString.Key:Any] = [.font:UIFont.systemFont(ofSize:17,weight:.semibold),.foregroundColor:palette.labelColor]
            let size = hint.size(withAttributes:attrs)
            hint.draw(at:CGPoint(x:bounds.midX-size.width/2,y:bounds.height*0.48),withAttributes:attrs)
            return
        }
        // Keypress popup clamped strictly inside extension bounds
        if options.popup, let pk = popupKey, !UIAccessibility.isReduceMotionEnabled {
            let r = pk.rect(in: bounds)
            let popW = max(r.width * 1.25, 42)
            let popH = r.height * 1.22
            let popX = min(max(r.midX - popW / 2, 4), bounds.width - popW - 4)
            let popY = max(r.minY - popH - 4, 2)
            let popRect = CGRect(x: popX, y: popY, width: popW, height: popH)
            let popPath = UIBezierPath(roundedRect: popRect, cornerRadius: 10)
            palette.pressedFill.setFill()
            popPath.fill()
            palette.rimHighlight.setStroke()
            popPath.lineWidth = 1.0
            popPath.stroke()

            let text = displayLabel(for: pk) as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26, weight: .medium),
                .foregroundColor: palette.labelColor
            ]
            let sz = text.size(withAttributes: attrs)
            text.draw(in: CGRect(x: popRect.midX - sz.width / 2, y: popRect.midY - sz.height / 2, width: sz.width, height: sz.height), withAttributes: attrs)
        }

        // Swipe trail
        if options.trail && swipeTrail.count > 1 && trailTimes.count==swipeTrail.count {
            ctx.saveGState()
            ctx.setStrokeColor((theme.isLight ? UIColor.systemBlue : UIColor(red:0.62,green:0.78,blue:1,alpha:0.9)).cgColor)
            ctx.setLineWidth(4.0)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            var last=swipeTrail[0]
            for i in 1..<swipeTrail.count {
                let a=swipeTrail[i-1],b=swipeTrail[i]
                let end=i==swipeTrail.count-1 ? b:CGPoint(x:(a.x+b.x)/2,y:(a.y+b.y)/2)
                let dt=max(4.0,trailTimes[i]-trailTimes[i-1])
                let speed=min(1,hypot(b.x-a.x,b.y-a.y)/CGFloat(dt*2.4))
                let taper=min(1,CGFloat(i)/6)
                ctx.setLineWidth(1.2+taper*(3.2-speed))
                ctx.move(to:last)
                ctx.addQuadCurve(to:end,control:a)
                ctx.strokePath()
                last=end
            }
            ctx.restoreGState()
        }
    }

    private func displayLabel(for key: KeySpec) -> String {
        switch key.label {
        case "SHIFT": return shiftState == 2 ? "⇪" : (shiftState == 1 ? "⬆" : "⇧")
        case "BKSP": return "⌫"
        case "EMOJI": return "☺"
        case "SPACE_GLYPH": return "␣"
        case "SEARCH": return returnKeyDisplayLabel()
        default:
            if key.kind == "char" && shiftState > 0 { return key.label.uppercased() }
            return key.label
        }
    }

    private func returnKeyDisplayLabel() -> String {
        switch returnKeyType {
        case .search, .google, .yahoo: return "⌕"
        case .go: return "Go"
        case .send: return "Send"
        case .done: return "Done"
        case .next: return "Next"
        default: return "↵"
        }
    }
}


private final class AccessibleKey: UIAccessibilityElement {
    var activate: (() -> Bool)?
    override func accessibilityActivate() -> Bool { activate?() ?? false }
}

private final class FeedbackOverlay: UIView {
    weak var owner: KeyboardCanvasView?
    override func draw(_ rect:CGRect) { owner?.drawFeedback() }
}

final class KeycapView: UIView {
    private(set) var keyID = ""
    var options=Options()
    let hint=UILabel()
    let title = UILabel()
    let icon = UIImageView()
    private var base = UIColor.clear
    private(set) var highlight = UIColor.clear
    private var lightCap = false
    private var shine:CGFloat = 0
    private var edgeColor = UIColor.clear
    private var artwork: UIBezierPath?
    private var artworkStyle: KeyShapeStyle?
    private var artworkFrame: CGRect = .null
    private(set) var artworkOutline: KeycapOutline?
    private(set) var feedbackPath: CGPath?
    #if DEBUG
    var testArtworkIdentity:ObjectIdentifier? { artwork.map{ObjectIdentifier($0)} }
    var testArtworkPath:CGPath? { artwork?.cgPath }
    #endif
    private func updateArtwork(_ key:KeySpec)->KeycapOutline {
        let style=options.shapeStyle
        let outline=style.outline(in:bounds,radius:CGFloat(options.radius),kind:key.kind)
        if artworkOutline != outline || artworkFrame != frame || artworkStyle != style {
            artworkOutline=outline;artworkFrame=frame;artworkStyle=style
            let positioned=outline.offsetBy(dx:frame.minX-bounds.minX,dy:frame.minY-bounds.minY)
            // Match the legacy draw/press dimensions for Classic, and keep
            // new shape highlights on precisely their painted silhouettes.
            let paint=UIBezierPath(cgPath:positioned.path(inset:0.3))
            paint.lineWidth=0.55
            artwork=paint
            feedbackPath=outline.path(inset:style == .classic ? 0 : 0.3)
        }
        return outline
    }
    func finish(amount:CGFloat, light:Bool) {
        lightCap=light
        shine=amount
    }
    func drawPill(in ctx:CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.setAlpha(alpha)
        guard let path=artwork else{return}
        base.setFill()
        path.fill()
        if options.edge || UIAccessibility.isDarkerSystemColorsEnabled {
            edgeColor.setStroke()
            path.stroke()
        }
        if shine>0,let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),
            colors:[UIColor.white.withAlphaComponent(shine*(lightCap ? 0.46 : 0.18)).cgColor,
                    UIColor.white.withAlphaComponent(0).cgColor,
                    UIColor.white.withAlphaComponent(shine*(lightCap ? 0.22 : 0.07)).cgColor] as CFArray,
            locations:[0,0.35,1]){
            path.addClip()
            ctx.drawLinearGradient(gradient,start:CGPoint(x:frame.midX,y:frame.minY),
                                   end:CGPoint(x:frame.midX,y:frame.maxY),options:[])
        }
    }
    var pressed = false {
        didSet {
            guard oldValue != pressed else { return }
            layer.removeAnimation(forKey:"keyDepth")
            guard options.animations, !UIAccessibility.isReduceMotionEnabled else { return }
            let animation = CABasicAnimation(keyPath:"transform.scale")
            animation.fromValue = pressed ? 1.0 : 0.94
            animation.toValue = pressed ? 0.94 : 1.0
            // Feedback begins on touch-down. Keep the brief depth effect
            // closer to the cadence of alternating thumbs at 60 Hz.
            animation.duration = pressed ? 0.033 : 0.066
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = !pressed
            layer.add(animation,forKey:"keyDepth")
        }
    }

    override init(frame:CGRect) {
        super.init(frame:frame)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        layer.cornerCurve = .continuous
        title.textAlignment = .center
        title.contentMode = .redraw
        title.layer.needsDisplayOnBoundsChange = true
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.65
        icon.contentMode = .scaleAspectFit
        addSubview(hint)
        addSubview(title)
        addSubview(icon)
    }
    required init?(coder:NSCoder) { fatalError("Programmatic keycaps only") }

    func configure(_ key:KeySpec,display:String,shift:Int,palette:KeycapPalette) {
        if keyID != key.id || !options.animations || UIAccessibility.isReduceMotionEnabled {
            layer.removeAnimation(forKey:"keyDepth")
        }
        keyID = key.id
        let primary=key.id=="return_action" && display != "↵" && !options.custom
        let style=options.shapeStyle
        let outline=updateArtwork(key)
        let visual=outline.rect
        let contentW=visual.width
        let contentH=visual.height
        layer.cornerRadius = outline.radius
        edgeColor = palette.rimHighlight
        switch key.kind {
        case "action": base = palette.actionFill
        case "modifier","pill_modifier","rail_op": base = palette.modifierFill
        default: base = palette.regularFill
        }
        hint.text = Options.quickHolds[key.label] ?? Options.quoteHolds[key.label]?.joined() ?? (key.label=="." ? "…" : (options.hints ? Options.symbols[key.label] : nil))
        hint.font = .systemFont(ofSize:min(10,contentH*0.27))
        hint.textColor = palette.labelColor.withAlphaComponent(0.68)
        let centredHint=style != .classic && style != .squared && !(hint.text ?? "").isEmpty
        if centredHint {
            // A corner hint would sit outside an oval/circle. Centre it
            // near the top and reserve a short band for the main legend.
            let width=min(18,contentW*0.58)
            hint.textAlignment = .center
            hint.frame=CGRect(x:visual.midX-width/2,y:visual.minY+1,width:width,height:contentH*0.29)
        }else{
            hint.textAlignment = .natural
            hint.frame=CGRect(x:visual.maxX-12,y:visual.minY+1,width:11,height:contentH*0.31)
        }
        if options.native {
            base = lightCap ? .white : UIColor(white:0.31,alpha:1)
        } else if options.custom {
            base = UIColor(hue:options.hue,saturation:lightCap ? 0.22 : 0.62,brightness:lightCap ? 1 : 0.36,alpha:1)
        }
        if shine>0 && options.finish == .clear {
            base=base.withAlphaComponent(lightCap ? 0.32 : 0.4)
        }
        if primary { base=UIColor(red:0.055,green:0.37,blue:0.88,alpha:1) }
        highlight = primary ? UIColor(red:0.04,green:0.27,blue:0.68,alpha:1) : palette.pressedFill
        backgroundColor = .clear
        let symbol:String?
        switch keyID {
        case "backspace": symbol = "delete.left"
        case "mode_emoji": symbol = "face.smiling"
        case "shift": symbol = shift == 2 ? "capslock.fill" : (shift == 1 ? "shift.fill" : "shift")
        case "return_action": symbol = display == "⌕" ? "magnifyingglass" : (display == "↵" ? "return" : nil)
        default: symbol = nil
        }
        let side = min(23,min(contentW*0.69,contentH*0.64))
        icon.frame = CGRect(x:visual.midX-side/2,y:visual.midY-side/2,width:side,height:side)
        icon.tintColor = primary ? .white : palette.labelColor
        icon.image = symbol.flatMap { UIImage(systemName:$0,withConfiguration:UIImage.SymbolConfiguration(pointSize:side,weight:.medium)) }
        icon.isHidden = icon.image == nil
        title.isHidden = !icon.isHidden
        title.text = display
        title.textColor = primary ? .white : palette.labelColor
        let twoLines = display.contains("\n")
        title.numberOfLines = twoLines ? 2 : 1
        title.adjustsFontSizeToFitWidth = !twoLines
        let size:CGFloat
        let titleY=visual.minY+(centredHint ? contentH*0.24 : 0)
        let legendHeight=centredHint ? max(0,visual.maxY-titleY) : contentH
        if twoLines { size = min(13,legendHeight*0.37) }
        else if display.count > 2 { size = min(14,legendHeight*0.52) }
        else if key.kind == "digit_wide" { size = min(27,legendHeight*0.69) }
        else { size = min(options.native ? 23 : CGFloat(options.size),min(legendHeight*0.72,contentW*0.8)) }
        let font=UIFont.systemFont(ofSize:size,weight:display.count > 2 || lightCap ? .medium : .regular)
        title.font = options.native ? font : UIFont(descriptor:font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor,size:size)
        let inset=style == .classic || style == .squared ? 1 : max(1,contentW*0.05)
        title.frame=CGRect(x:visual.minX+inset,y:titleY,
                           width:max(1,contentW-inset*2),height:legendHeight)
        if title.frame.maxY > visual.maxY {
            title.frame.size.height=max(0,title.frame.height-(title.frame.maxY-visual.maxY))
        }
        title.setNeedsDisplay()
    }
}
