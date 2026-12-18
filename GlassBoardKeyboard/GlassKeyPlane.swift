import UIKit

/// A single render group behind the existing touch surface. Each lens is
/// persistent. Touch feedback never allocates an effect or rebuilds this group.
@available(iOS 26.0, *)
@MainActor final class GlassKeyPlane: UIVisualEffectView {
    private(set) var lenses = [UIVisualEffectView]()
    private var finish: Finish?
    private var tint: UIColor?
    private var dark: Bool?

    init() {
        let group = UIGlassContainerEffect()
        group.spacing = 0
        super.init(effect:group)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
    }
    required init?(coder:NSCoder) { fatalError("Programmatic glass") }

    func sync(keys:[KeySpec], toolbarHeight:CGFloat, theme:KeyboardTheme, options:Options, amount:CGFloat) {
        let clear = options.finish == .clear
        let tone = theme.isLight ? UIColor.white : theme.accent
        let ink = tone.withAlphaComponent((clear ? 0.08 : 0.14) * amount)
        let changed = finish != options.finish || tint != ink || dark != !theme.isLight
        if changed {
            finish = options.finish
            tint = ink
            dark = !theme.isLight
            overrideUserInterfaceStyle = theme.isLight ? .light : .dark
        }
        // Last shape is the toolbar. Leave gaps open even on compact layouts.
        for index in 0...keys.count {
            let lens:UIVisualEffectView
            if index == lenses.count {
                lens = UIVisualEffectView(effect:nil)
                lenses.append(lens)
                contentView.addSubview(lens)
            } else { lens = lenses[index] }
            if changed || lens.effect == nil {
                let glass = UIGlassEffect(style:clear ? .clear : .regular)
                glass.tintColor = ink
                lens.effect = glass
            }
            let box:CGRect
            let pill:Bool
            if index == keys.count {
                box = CGRect(x:4,y:4,width:max(0,bounds.width-8),height:max(0,toolbarHeight-8))
                pill = true
            } else {
                let key=keys[index]
                box=key.rect(in:bounds)
                pill=key.kind=="pill_modifier" || key.kind=="action"
            }
            lens.frame=box
            let half=min(box.width,box.height)/2
            lens.cornerConfiguration = .uniformCorners(radius:.fixed(pill ? half : min(half,CGFloat(options.radius))))
        }
        while lenses.count > keys.count+1 { lenses.removeLast().removeFromSuperview() }
    }
}
