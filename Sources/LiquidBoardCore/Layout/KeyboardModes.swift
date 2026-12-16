import Foundation
import CoreGraphics

public enum ShiftState: String, Codable, Sendable {
    case off
    case shifted
    case capsLocked

    public var isUppercased: Bool {
        self != .off
    }
}

public enum ContextActionKind: String, Codable, Sendable {
    case returnKey
    case search
    case go
    case done
    case send
    case next

    public var symbolName: String {
        switch self {
        case .search: return "magnifyingglass"
        case .go: return "arrow.right"
        case .done: return "checkmark"
        case .send: return "paperplane.fill"
        case .next: return "arrow.forward.to.line"
        case .returnKey: return "return"
        }
    }

    public var voiceOverLabel: String {
        switch self {
        case .search: return "Search"
        case .go: return "Go"
        case .done: return "Done"
        case .send: return "Send"
        case .next: return "Next"
        case .returnKey: return "Return"
        }
    }
}

public enum ToolbarAction: String, CaseIterable, Sendable {
    case menu
    case clipboard
    case translate
    case settings
    case dictationOrSwitch
}

public enum KeyHitTester {
    /// Finds the key at `point` in `size`. If `point` lands in a tiny inter-key gap within
    /// `maxSnapDistance` points of a key's bounds, snaps to the nearest key center.
    public static func hitTest(
        point: CGPoint,
        in size: CGSize,
        keys: [KeySpec],
        maxSnapDistance: CGFloat = 10
    ) -> KeySpec? {
        for key in keys {
            if key.frame.rect(in: size).contains(point) {
                return key
            }
        }
        var bestKey: KeySpec?
        var bestDist = maxSnapDistance * maxSnapDistance
        for key in keys {
            let rect = key.frame.rect(in: size)
            let clampedX = min(max(point.x, rect.minX), rect.maxX)
            let clampedY = min(max(point.y, rect.minY), rect.maxY)
            let dx = point.x - clampedX
            let dy = point.y - clampedY
            let distSq = dx * dx + dy * dy
            if distSq <= bestDist {
                bestDist = distSq
                bestKey = key
            }
        }
        return bestKey
    }
}
