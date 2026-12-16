import UIKit
import SwiftUI
import LiquidBoardCore

/// Multi-touch UIKit overlay supporting simultaneous two-thumb bursts,
/// swipe gesture tracking, long-press popups, and accelerating repeat backspace.
final class MultiTouchKeyOverlay: UIView {
    var keysProvider: () -> [KeySpec] = { [] }
    var onKeyDown: ((KeySpec, CGRect) -> Void)?
    var onKeyTap: ((KeySpec) -> Void)?
    var onKeyUp: ((KeySpec) -> Void)?
    var onLongPressTrigger: ((KeySpec, CGRect) -> Void)?
    var onLongPressSelect: ((String) -> Void)?
    var onSwipeMoved: (([SwipePoint], [CGPoint]) -> Void)?
    var onSwipeEnded: (([SwipePoint]) -> Void)?
    var onRepeatBackspace: (() -> Void)?
    var swipeEnabledProvider: () -> Bool = { true }

    private struct TouchSession {
        var initialKey: KeySpec
        var startPoint: CGPoint
        var startTime: TimeInterval
        var points: [SwipePoint]
        var rawPoints: [CGPoint]
        var isSwiping: Bool
        var longPressWorkItem: DispatchWorkItem?
        var repeatTimer: Timer?
    }

    private var activeTouches: [UITouch: TouchSession] = [:]

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let keys = keysProvider()
        for touch in touches {
            let pt = touch.location(in: self)
            guard let key = KeyHitTester.hitTest(point: pt, in: bounds.size, keys: keys) else { continue }
            let rect = key.frame.rect(in: bounds.size)
            onKeyDown?(key, rect)

            let normPt = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
            var session = TouchSession(
                initialKey: key,
                startPoint: pt,
                startTime: touch.timestamp,
                points: [SwipePoint(location: normPt, timestamp: touch.timestamp)],
                rawPoints: [pt],
                isSwiping: false,
                longPressWorkItem: nil,
                repeatTimer: nil
            )

            if key.kind == .backspace {
                let timer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in
                    self?.startFastBackspace(for: touch)
                }
                session.repeatTimer = timer
            } else if !key.longPressOptions.isEmpty {
                let work = DispatchWorkItem { [weak self] in
                    guard let self, let s = self.activeTouches[touch], !s.isSwiping else { return }
                    self.onLongPressTrigger?(key, rect)
                }
                session.longPressWorkItem = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.36, execute: work)
            }

            activeTouches[touch] = session
        }
    }

    private func startFastBackspace(for touch: UITouch) {
        guard var session = activeTouches[touch] else { return }
        onRepeatBackspace?()
        session.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.075, repeats: true) { [weak self] _ in
            self?.onRepeatBackspace?()
        }
        activeTouches[touch] = session
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard var session = activeTouches[touch] else { continue }
            let pt = touch.location(in: self)
            let dist = hypot(pt.x - session.startPoint.x, pt.y - session.startPoint.y)

            let canSwipe = swipeEnabledProvider() &&
                session.initialKey.kind == .character &&
                session.initialKey.output.first?.isLetter == true &&
                activeTouches.count == 1

            if canSwipe && dist > 18 {
                session.isSwiping = true
                session.longPressWorkItem?.cancel()
            }

            if session.isSwiping {
                let normPt = CGPoint(x: pt.x / max(bounds.width, 1), y: pt.y / max(bounds.height, 1))
                session.points.append(SwipePoint(location: normPt, timestamp: touch.timestamp))
                session.rawPoints.append(pt)
                onSwipeMoved?(session.points, session.rawPoints)
            }

            activeTouches[touch] = session
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let session = activeTouches.removeValue(forKey: touch) else { continue }
            session.longPressWorkItem?.cancel()
            session.repeatTimer?.invalidate()
            onKeyUp?(session.initialKey)

            if session.isSwiping {
                onSwipeEnded?(session.points)
            } else {
                let pt = touch.location(in: self)
                let rect = session.initialKey.frame.rect(in: bounds.size)
                // Allow slight finger drift (up to 16pt) on fast two-thumb taps
                if rect.insetBy(dx: -16, dy: -16).contains(pt) {
                    onKeyTap?(session.initialKey)
                } else if let hit = KeyHitTester.hitTest(point: pt, in: bounds.size, keys: keysProvider(), maxSnapDistance: 10) {
                    onKeyTap?(hit)
                }
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let session = activeTouches.removeValue(forKey: touch) else { continue }
            session.longPressWorkItem?.cancel()
            session.repeatTimer?.invalidate()
            onKeyUp?(session.initialKey)
        }
        onSwipeMoved?([], [])
    }
}

struct MultiTouchOverlayRepresentable: UIViewRepresentable {
    let keys: [KeySpec]
    let swipeEnabled: Bool
    let onKeyDown: (KeySpec, CGRect) -> Void
    let onKeyTap: (KeySpec) -> Void
    let onKeyUp: (KeySpec) -> Void
    let onLongPressTrigger: (KeySpec, CGRect) -> Void
    let onSwipeMoved: ([SwipePoint], [CGPoint]) -> Void
    let onSwipeEnded: ([SwipePoint]) -> Void
    let onRepeatBackspace: () -> Void

    func makeUIView(context: Context) -> MultiTouchKeyOverlay {
        let v = MultiTouchKeyOverlay()
        updateCallbacks(v)
        return v
    }

    func updateUIView(_ uiView: MultiTouchKeyOverlay, context: Context) {
        updateCallbacks(uiView)
    }

    private func updateCallbacks(_ v: MultiTouchKeyOverlay) {
        v.keysProvider = { keys }
        v.swipeEnabledProvider = { swipeEnabled }
        v.onKeyDown = onKeyDown
        v.onKeyTap = onKeyTap
        v.onKeyUp = onKeyUp
        v.onLongPressTrigger = onLongPressTrigger
        v.onSwipeMoved = onSwipeMoved
        v.onSwipeEnded = onSwipeEnded
        v.onRepeatBackspace = onRepeatBackspace
    }
}
