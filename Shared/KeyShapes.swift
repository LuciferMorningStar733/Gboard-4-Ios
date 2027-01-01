import CoreGraphics
import SwiftUI

/// Render-only silhouette. Persistence uses stable IDs, not localized labels.
/// No layout, touch, accessibility or native-engine geometry depends on it.
enum KeyShapeStyle: String, CaseIterable, Identifiable, Hashable {
    case classic, capsule, oval, circle, softSquare, squared
    var id:String { rawValue }
    var title:String {
        switch self {
        case .classic:return "Classic Rounded"
        case .capsule:return "Capsule"
        case .oval:return "Oval"
        case .circle:return "Circle"
        case .softSquare:return "Soft Square"
        case .squared:return "Squared"
        }
    }
    func outline(in bounds:CGRect,radius:CGFloat,kind:String)->KeycapOutline {
        let half=max(0,min(bounds.width,bounds.height)/2)
        let ordinary=kind=="char" || kind=="digit" || kind=="symbol"
        // Space, action, modifier and wide number-pad keys retain their
        // whole visual width. Only ordinary compact keys become inscribed.
        let compact=ordinary && bounds.width<=bounds.height*1.6
        func inscribed(_ scale:CGFloat)->CGRect {
            let side=max(0,half*2*scale)
            return CGRect(x:bounds.midX-side/2,y:bounds.midY-side/2,width:side,height:side)
        }
        switch self {
        case .classic:
            let pill=kind=="pill_modifier" || kind=="action"
            return KeycapOutline(rect:bounds,radius:pill ? half : min(radius,half),ellipse:false)
        case .capsule:
            return KeycapOutline(rect:bounds,radius:half,ellipse:false)
        case .oval:
            return KeycapOutline(rect:bounds,radius:0,ellipse:true)
        case .circle:
            return compact ? KeycapOutline(rect:inscribed(0.94),radius:0,ellipse:true)
                : KeycapOutline(rect:bounds,radius:half,ellipse:false)
        case .softSquare:
            let box=compact ? inscribed(0.94) : bounds
            return KeycapOutline(rect:box,radius:min(box.width,box.height)*0.24,ellipse:false)
        case .squared:
            return KeycapOutline(rect:bounds,radius:min(1.5,half),ellipse:false)
        }
    }
}

/// Geometry is purely decorative; bounds of the original key never shrink.
struct KeycapOutline:Equatable {
    let rect:CGRect
    let radius:CGFloat
    let ellipse:Bool
    func path(inset:CGFloat=0)->CGPath {
        let box=rect.insetBy(dx:inset,dy:inset)
        guard box.width>0,box.height>0 else{return CGMutablePath()}
        if ellipse{return CGPath(ellipseIn:box,transform:nil)}
        let corner=max(0,min(radius,min(box.width,box.height)/2))
        return CGPath(roundedRect:box,cornerWidth:corner,cornerHeight:corner,transform:nil)
    }
    func offsetBy(dx:CGFloat,dy:CGFloat)->Self {
        Self(rect:rect.offsetBy(dx:dx,dy:dy),radius:radius,ellipse:ellipse)
    }
}

struct KeycapPreviewShape:Shape {
    let style:KeyShapeStyle
    let radius:CGFloat
    let kind:String
    func path(in rect:CGRect)->Path {
        Path(style.outline(in:rect,radius:radius,kind:kind).path())
    }
}
