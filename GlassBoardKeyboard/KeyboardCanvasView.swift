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

    public var page: KeyboardPage = .letters { didSet { setNeedsDisplay() } }
    public var shiftState: Int = 0 { didSet { setNeedsDisplay() } } // 0=lower, 1=shift, 2=caps
    public var returnKeyType: UIReturnKeyType = .default { didSet { setNeedsDisplay() } }
    public var glassEnabled: Bool = true { didSet { setNeedsDisplay() } }

    private let spec: LayoutSpec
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
        for touch in touches {
            let pt = touch.location(in: self)
            guard let key = keyAt(point: pt) else { continue }
            let id = ObjectIdentifier(touch)
            let norm = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
            activeTouches[id] = (key, pt, now, [norm])
            popupKey = (key.kind == "char" || key.kind == "digit" || key.kind == "symbol") ? key : nil

            if key.id == "backspace" {
                delegate?.canvasDidTapKey(key)
                startBackspaceRepeat()
            }
        }
        setNeedsDisplay()
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard var entry = activeTouches[id] else { continue }
            let pt = touch.location(in: self)
            let norm = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
            entry.path.append(norm)
            activeTouches[id] = entry
            if page == .letters && activeTouches.count == 1 && entry.key.kind == "char" {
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
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let entry = activeTouches.removeValue(forKey: id) else { continue }
            if entry.key.id == "backspace" {
                stopBackspaceRepeat()
                continue
            }
            let durationMs = (now - entry.startTime) * 1000.0
            let endPt = touch.location(in: self)
            let moved = hypot(endPt.x - entry.start.x, endPt.y - entry.start.y)

            if page == .letters && entry.key.kind == "char" && moved > 36.0 && durationMs >= 60.0 {
                delegate?.canvasDidCommitSwipe(points: entry.path, durationMs: durationMs)
            } else if durationMs >= 420.0, moved < 18.0, let alt = Self.accentMap[entry.key.label]?.first {
                delegate?.canvasDidLongPressKey(entry.key, accent: alt)
            } else {
                delegate?.canvasDidTapKey(entry.key)
            }
        }
        swipeTrail.removeAll()
        popupKey = nil
        setNeedsDisplay()
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { activeTouches.removeValue(forKey: ObjectIdentifier(touch)) }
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
                let fontSize: CGFloat = (display.count > 2 || display.contains("\n")) ? 13.0 : 20.0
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
