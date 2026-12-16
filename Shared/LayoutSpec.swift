import Foundation
import CoreGraphics

public enum KeyboardPage: String, CaseIterable, Codable {
    case letters
    case symbols
    case symbols2
    case numpad
}

public enum HeightPreset: String, CaseIterable, Identifiable, Codable {
    case compact
    case reference
    case tall

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .compact: return "Compact (Low-Profile)"
        case .reference: return "Reference (Photo Match)"
        case .tall: return "Tall"
        }
    }
    public var baseHeightPt: CGFloat {
        switch self {
        case .compact: return 248.0
        case .reference: return 280.0
        case .tall: return 312.0
        }
    }
}

public struct KeySpec: Codable, Identifiable, Equatable {
    public let id: String
    public let label: String
    public let kind: String
    public let x: CGFloat
    public let y: CGFloat
    public let w: CGFloat
    public let h: CGFloat
    public let cx: CGFloat
    public let cy: CGFloat

    public func rect(in bounds: CGRect) -> CGRect {
        CGRect(
            x: bounds.minX + x * bounds.width,
            y: bounds.minY + y * bounds.height,
            width: w * bounds.width,
            height: h * bounds.height
        )
    }
}

public struct ToolbarItemSpec: Codable, Identifiable {
    public let id: String
    public let label: String
    public let sfSymbol: String
    public let cx: CGFloat
    public let cy: CGFloat
    public let note: String?
}

public struct PageSpec: Codable {
    public let inferred: Bool
    public let note: String?
    public let keys: [KeySpec]
}

public struct LayoutSpec: Codable {
    public let version: String
    public let referenceDevice: String
    public let toolbarHeightRatio: CGFloat
    public let toolbar: [ToolbarItemSpec]
    public let pages: [String: PageSpec]

    public static func loadBundled() -> LayoutSpec {
        let bundles = [Bundle.main, Bundle(for: BundleToken.self)]
        for bundle in bundles {
            if let url = bundle.url(forResource: "layout_spec", withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(LayoutSpec.self, from: data) {
                return decoded
            }
        }
        fatalError("Missing layout_spec.json in bundle")
    }

    public func keys(for page: KeyboardPage) -> [KeySpec] {
        pages[page.rawValue]?.keys ?? []
    }

    public func resolvedHeight(preset: HeightPreset, fineOffsetPt: CGFloat, isLandscape: Bool) -> CGFloat {
        let raw = preset.baseHeightPt + fineOffsetPt
        if isLandscape {
            return min(max(raw * 0.78, 192.0), 232.0)
        }
        return min(max(raw, 224.0), 344.0)
    }
}

private final class BundleToken {}
