import SwiftUI
import UIKit

/// Dark charcoal/slate Liquid Glass styling that preserves identical key geometry
/// whether glass is enabled or disabled, and respects iOS accessibility settings.
public struct GlassSurfaceBackdrop: View {
    public var glassEnabled: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    public init(glassEnabled: Bool) {
        self.glassEnabled = glassEnabled
    }

    public var body: some View {
        let useGlass = glassEnabled && !reduceTransparency && contrast != .increased
        let baseColor = contrast == .increased
            ? Color(red: 0.08, green: 0.09, blue: 0.11)
            : Color(red: 0.11, green: 0.12, blue: 0.15).opacity(useGlass ? 0.72 : 1)

        ZStack {
            baseColor
            if useGlass {
                if #available(iOS 26.0, *) {
                    // Single grouped Liquid Glass surface behind the keyboard rather than per-key blur passes
                    GlassEffectContainer(spacing: 8) {
                        RoundedRectangle(cornerRadius: 0)
                            .fill(.clear)
                            .glassEffect(.regular.tint(Color(red: 0.14, green: 0.16, blue: 0.21).opacity(0.35)), in: .rect(cornerRadius: 0))
                    }
                } else {
                    Rectangle().fill(.ultraThinMaterial)
                }
            }
        }
        .ignoresSafeArea()
    }
}

public struct KeycapPalette {
    public let regularFill: UIColor
    public let modifierFill: UIColor
    public let actionFill: UIColor
    public let pressedFill: UIColor
    public let rimHighlight: UIColor
    public let labelColor: UIColor

    public static func resolved(glassEnabled: Bool) -> KeycapPalette {
        let reduceTrans = UIAccessibility.isReduceTransparencyEnabled
        let highContrast = UIAccessibility.isDarkerSystemColorsEnabled
        let alphaBoost: CGFloat = (reduceTrans || !glassEnabled || highContrast) ? 0.96 : 0.84

        return KeycapPalette(
            regularFill: UIColor(red: 0.23, green: 0.25, blue: 0.30, alpha: alphaBoost),
            modifierFill: UIColor(red: 0.17, green: 0.19, blue: 0.23, alpha: alphaBoost),
            actionFill: UIColor(red: 0.30, green: 0.37, blue: 0.50, alpha: min(alphaBoost + 0.08, 1.0)),
            pressedFill: UIColor(red: 0.37, green: 0.42, blue: 0.52, alpha: 0.96),
            rimHighlight: UIColor(white: 1.0, alpha: highContrast ? 0.42 : 0.22),
            labelColor: UIColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 1.0)
        )
    }
}
