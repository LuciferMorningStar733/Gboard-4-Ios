import SwiftUI
import UIKit

enum KeyboardTheme: String, Codable, CaseIterable {
    case frost = "Frost Glass"
    case graphite = "Graphite Glass"
    case ocean = "Ocean Glass"
    case violet = "Violet Glass"
    case dark = "Classic Dark"
    case white = "Classic White"

    var isLight:Bool { self == .frost || self == .white }
    var isGlass: Bool { self != .dark && self != .white }
    var base: UIColor {
        switch self {
        case .frost: return UIColor(rgb:0xe0e5ee)
        case .graphite: return UIColor(rgb:0x151922)
        case .ocean: return UIColor(rgb:0x062437)
        case .violet: return UIColor(rgb:0x241634)
        case .dark: return UIColor(rgb:0x141416)
        case .white: return UIColor(rgb:0xe5e8ee)
        }
    }
    var accent: UIColor {
        switch self {
        case .frost: return UIColor(rgb:0x88a9ef)
        case .graphite: return UIColor(rgb:0x708eae)
        case .ocean: return UIColor(rgb:0x12b2cb)
        case .violet: return UIColor(rgb:0xb175f8)
        case .dark: return UIColor(rgb:0x5a5a60)
        case .white: return UIColor(rgb:0xaecfff)
        }
    }
    var ink: UIColor { isLight ? UIColor(rgb:0x10151f) : .white }
}

private extension UIColor {
    convenience init(rgb:Int) {
        self.init(red:CGFloat(rgb >> 16)/255,green:CGFloat((rgb >> 8)&255)/255,blue:CGFloat(rgb&255)/255,alpha:1)
    }
}

struct GlassSurfaceBackdrop: View {
    var theme: KeyboardTheme
    var strength: Double
    var finish:Finish = .frosted
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let amount = theme.isGlass && !reduceTransparency && contrast != .increased ? strength : 0
        let light = theme.isLight
        let clear = finish == .clear
        let base = Color(uiColor:theme.base)
        let accent = Color(uiColor:theme.accent)
        ZStack {
            // Keep one unglazed field behind the grouped lenses. The system
            // keyboard backdrop can be uniform, so supply local colour and light.
            base.opacity(1 - (clear ? 0.72 : 0.55) * amount)
            if amount > 0 {
                if #available(iOS 26.0, *) {
                    // The glass lives on the controls, never glass over glass.
                    Color.clear
                } else if finish != .drawn {
                    Rectangle().fill(.ultraThinMaterial)
                }
                RadialGradient(colors:[accent.opacity((light ? 0.56 : 0.49)*amount),.clear],
                               center:UnitPoint(x:0.95,y:0.92),startRadius:0,endRadius:234)
                RadialGradient(colors:[Color.indigo.opacity((light ? 0.26 : 0.29)*amount),.clear],
                               center:UnitPoint(x:0.08,y:0.02),startRadius:0,endRadius:193)
                LinearGradient(colors:[.clear,Color.white.opacity((light ? 0.44 : 0.09)*amount),.clear],
                               startPoint:.topLeading,endPoint:.bottomTrailing)
                base.opacity((light ? 0.09 : 0.30)*amount)
            }
        }
        .environment(\.colorScheme,theme.isLight ? .light : .dark)
        .ignoresSafeArea()
    }
}

struct KeycapPalette {
    let regularFill, modifierFill, actionFill, pressedFill, rimHighlight, labelColor: UIColor

    static func resolved(theme:KeyboardTheme,strength:Double,
                         reduced:Bool = UIAccessibility.isReduceTransparencyEnabled,
                         high:Bool = UIAccessibility.isDarkerSystemColorsEnabled) -> KeycapPalette {
        let rim = theme.ink.withAlphaComponent(high ? 0.55 : 0.14)
        if theme == .white {
            return KeycapPalette(regularFill:.white,modifierFill:UIColor(rgb:0xcbd1db),actionFill:theme.accent,
                pressedFill:UIColor(rgb:0xbac6d6),rimHighlight:rim,labelColor:theme.ink)
        }
        if theme == .dark {
            return KeycapPalette(regularFill:UIColor(rgb:0x363638),modifierFill:UIColor(rgb:0x262628),
                actionFill:theme.accent,pressedFill:UIColor(rgb:0x5d5d63),rimHighlight:rim,labelColor:.white)
        }
        let amount = reduced || high ? 0 : CGFloat(strength)
        if theme == .frost {
            return KeycapPalette(regularFill:UIColor.white.withAlphaComponent(1-0.43*amount),
                modifierFill:UIColor(rgb:0xd3dcec).withAlphaComponent(1-0.34*amount),
                actionFill:UIColor(rgb:0xc5d9ff).withAlphaComponent(1-0.40*amount),
                pressedFill:UIColor(rgb:0xbac9df),rimHighlight:theme.ink.withAlphaComponent(high ? 0.60 : 0.14),labelColor:theme.ink)
        }
        let key:UIColor = theme == .ocean ? UIColor(rgb:0x185169) :
            (theme == .violet ? UIColor(rgb:0x50346e) : UIColor(rgb:0x414956))
        let action:UIColor = theme == .ocean ? UIColor(rgb:0x00647b) :
            (theme == .violet ? UIColor(rgb:0x7043ac) : UIColor(rgb:0x475e80))
        return KeycapPalette(regularFill:key.withAlphaComponent(1-0.56*amount),
            modifierFill:theme.base.withAlphaComponent(1-0.35*amount),
            actionFill:action.withAlphaComponent(1-0.15*amount),pressedFill:action,
            rimHighlight:high ? rim : UIColor.white.withAlphaComponent(0.08+0.20*amount),labelColor:.white)
    }
}
