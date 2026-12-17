import UIKit

public protocol KeyboardCanvasDelegate: AnyObject {
    func canvasDidTapKey(_ key: KeySpec)
    func canvasDidCommitSwipe(points: [CGPoint], durationMs: Double)
    func canvasDidLongPressKey(_ key: KeySpec, accent: String)
    func canvasDidRequestRepeatBackspace()
}

/// Raw multi-touch rollover UIView canvas for zero-latency two-thumb bursts,
/// keypress popups clamped inside extension bounds, repeat backspace, and glide-swipe capture.
public final class KeyboardCanvasView: UIView {
    public weak var delegate: KeyboardCanvasDelegate?

    public var page: KeyboardPage = .letters { didSet { setNeedsLayout(); setNeedsDisplay() } }
    public var swipeEnabled = true
    private var overlapping = Set<ObjectIdentifier>()
    private var order: [ObjectIdentifier] = []
    private var pending: [ObjectIdentifier: () -> Void] = [:]
    private func flush() {
        while let id = order.first, let action = pending.removeValue(forKey:id) {
            order.removeFirst()
            action()
        }
    }
    public override func layoutSubviews() {
        super.layoutSubviews()
        accessibilityElements = spec.keys(for:page).map { key in
            let item = AccessibleKey(accessibilityContainer:self)
            item.accessibilityTraits = .keyboardKey
            let names = ["space":"Space","backspace":"Delete","shift":"Shift","return_action":returnKeyType == .search ? "Search":"Return","mode_numpad":"Number pad","mode_emoji":"Emoji","mode_symbols2":"More symbols"]
            item.accessibilityLabel = names[key.id] ?? displayLabel(for:key)
            item.accessibilityFrameInContainerSpace = key.rect(in:bounds)
            item.activate = { [weak self] in self?.delegate?.canvasDidTapKey(key) }
            return item
        }
    }
    public var shiftState: Int = 0 { didSet { setNeedsDisplay() } } // 0=lower, 1=shift, 2=caps
    public var returnKeyType: UIReturnKeyType = .default { didSet { setNeedsLayout(); setNeedsDisplay() } }
    public var glassEnabled: Bool = true { didSet { setNeedsDisplay() } }

    private var spec: LayoutSpec { didSet { setNeedsLayout(); setNeedsDisplay() } }
    func updateLayout(_ spec: LayoutSpec) { self.spec = spec }
    private var activeTouches: [ObjectIdentifier: (key: KeySpec, start: CGPoint, startTime: CFTimeInterval, path: [CGPoint])] = [:]
    private var backspaceTimer: Timer?
    private var swipeTrail: [CGPoint] = []
    private var popupKey: KeySpec?

    private static let accentMap: [String: [String]] = [
        "a": ["à", "á", "â", "ä", "ā"],
        "e": ["è", "é", "ê", "ë"],
        "i": ["ì", "í", "î", "ï"],
        "o": ["ò", "ó", "ô", "ö"],
        "u": ["ù", "ú", "û", "ü"],
        "n": ["ñ"],
        ".": ["...", ",", "?", "!"],
        "-": ["–", "—", "_"],
        "₹": ["$", "€", "£"]
    ]

    public init(spec: LayoutSpec) {
        self.spec = spec
        super.init(frame: .zero)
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

    // MARK: - Multi-Touch Rollover Handling
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let now = CACurrentMediaTime()
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let pt = touch.location(in: self)
            guard let key = keyAt(point: pt) else { continue }
            let id = ObjectIdentifier(touch)
            let norm = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
            activeTouches[id] = (key, pt, now, [norm])
            order.append(id)
            if activeTouches.count > 1 { overlapping.formUnion(activeTouches.keys) }
            popupKey = (key.kind == "char" || key.kind == "digit" || key.kind == "symbol") ? key : nil

            if key.id == "backspace" {
                pending[id] = { [weak self] in self?.delegate?.canvasDidTapKey(key) }
                flush()
                startBackspaceRepeat()
            }
        }
        setNeedsDisplay()
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let id = ObjectIdentifier(touch)
            guard var entry = activeTouches[id] else { continue }
            let pt = touch.location(in: self)
            let norm = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
            entry.path.append(norm)
            activeTouches[id] = entry
            if swipeEnabled && page == .letters && activeTouches.count == 1 && entry.key.kind == "char" {
                let dist = hypot(pt.x - entry.start.x, pt.y - entry.start.y)
                if dist > 22.0 {
                    popupKey = nil
                    swipeTrail.append(pt)
                }
            }
        }
        if !swipeTrail.isEmpty { setNeedsDisplay() }
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let now = CACurrentMediaTime()
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let id = ObjectIdentifier(touch)
            guard let entry = activeTouches.removeValue(forKey: id) else { continue }
            let multi = overlapping.remove(id) != nil
            if entry.key.id == "backspace" {
                stopBackspaceRepeat()
                continue
            }
            let durationMs = (now - entry.startTime) * 1000.0
            let endPt = touch.location(in: self)
            let moved = hypot(endPt.x - entry.start.x, endPt.y - entry.start.y)

            pending[id] = { [weak self] in
                guard let self else { return }
                if self.swipeEnabled && !multi && self.page == .letters && entry.key.id.hasPrefix("char_") &&
                    moved > 36 && durationMs >= 110 && entry.path.count >= 5 {
                    self.delegate?.canvasDidCommitSwipe(points:entry.path,durationMs:durationMs)
                } else if durationMs >= 420, moved < 18, let options = Self.accentMap[entry.key.label] {
                    let index = min(options.count-1,Int((durationMs-420)/280))
                    self.delegate?.canvasDidLongPressKey(entry.key,accent:options[index])
                } else { self.delegate?.canvasDidTapKey(entry.key) }
            }
            flush()
        }
        swipeTrail.removeAll()
        popupKey = nil
        setNeedsDisplay()
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) { let id = ObjectIdentifier(touch)
            activeTouches.removeValue(forKey:id)
            overlapping.remove(id)
            order.removeAll { $0 == id }
            pending[id] = nil
        }
        flush()
        stopBackspaceRepeat()
        swipeTrail.removeAll()
        popupKey = nil
        setNeedsDisplay()
    }

    private func startBackspaceRepeat() {
        stopBackspaceRepeat()
        backspaceTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { [weak self] _ in
            self?.delegate?.canvasDidRequestRepeatBackspace()
        }
        backspaceTimer?.fireDate = Date().addingTimeInterval(0.42)
    }

    private func stopBackspaceRepeat() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
    }

    // MARK: - Drawing
    public override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let palette = KeycapPalette.resolved(glassEnabled: glassEnabled)
        let activeIDs = Set(activeTouches.values.map(\.key.id))

        for k in spec.keys(for: page) {
            let r = k.rect(in: bounds)
            let isPressed = activeIDs.contains(k.id)
            let corner: CGFloat = (k.kind == "pill_modifier" || k.kind == "action") ? r.height * 0.5 : 8.0
            let path = UIBezierPath(roundedRect: r, cornerRadius: corner)

            let fill: UIColor
            if isPressed {
                fill = palette.pressedFill
            } else if k.kind == "action" {
                fill = palette.actionFill
            } else if k.kind == "modifier" || k.kind == "pill_modifier" || k.kind == "rail_op" {
                fill = palette.modifierFill
            } else {
                fill = palette.regularFill
            }
            fill.setFill()
            path.fill()

            palette.rimHighlight.setStroke()
            path.lineWidth = 0.75
            path.stroke()

            let display = displayLabel(for: k)
            if !display.isEmpty {
                if display == "⌕", let symbol = UIImage(systemName:"magnifyingglass") {
                    let side = min(r.height*0.56,r.width*0.60)
                    symbol.withTintColor(.white,renderingMode:.alwaysOriginal).draw(in:CGRect(x:r.midX-side/2,y:r.midY-side/2,width:side,height:side))
                    continue
                }
                let fontSize: CGFloat = display.contains("\n") ? min(13,r.height*0.38) :
                    (display.count > 2 ? min(14,r.width/CGFloat(display.count)*1.45) : min(r.height*0.68,k.kind == "digit_wide" ? 27 : 21))
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: fontSize, weight: .regular),
                    .foregroundColor: palette.labelColor
                ]
                let ns = display as NSString
                let sz = ns.size(withAttributes: attrs)
                let drawRect = CGRect(x: r.midX - sz.width / 2, y: r.midY - sz.height / 2, width: sz.width, height: sz.height)
                ns.draw(in: drawRect, withAttributes: attrs)
            }
        }

        // Keypress popup clamped strictly inside extension bounds
        if let pk = popupKey, !UIAccessibility.isReduceMotionEnabled {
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
        if swipeTrail.count > 1 {
            ctx.saveGState()
            ctx.setStrokeColor(UIColor(red: 0.62, green: 0.78, blue: 1.0, alpha: 0.75).cgColor)
            ctx.setLineWidth(4.0)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: swipeTrail[0])
            for pt in swipeTrail.dropFirst() { ctx.addLine(to: pt) }
            ctx.strokePath()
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
    var activate: (() -> Void)?
    override func accessibilityActivate() -> Bool {
        activate?()
        return true
    }
}
