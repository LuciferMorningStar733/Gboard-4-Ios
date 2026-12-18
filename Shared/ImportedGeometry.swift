import Foundation
import CoreGraphics

// Coordinates are fractions of the full keyboard width, including vertical
// distances. No photo bytes or recognised text are stored in the profile.
struct ImportedGeometry:Codable,Equatable {
    var pitch:CGFloat
    var home:CGFloat
    var lower:CGFloat
    var height:CGFloat
    var gap:CGFloat
    var valid:Bool {
        (0.088...0.1001).contains(pitch) && (0.090...0.14).contains(home) &&
        (0.165...0.24).contains(lower) && (224...344).contains(height) &&
        (0.006...0.015).contains(gap) && home+8.5*pitch<=1 && lower+6.5*pitch<0.904
    }
    static func measure(_ points:[CGPoint])->Self? {
        guard points.count==5 else {return nil}
        let q=points[0],p=points[1],a=points[2],z=points[3],space=points[4]
        guard abs(q.y-p.y)<0.04,abs(q.x+p.x-1)<0.09,
              (0.06...0.19).contains(a.y-q.y),(0.06...0.19).contains(z.y-a.y),
              (0.06...0.19).contains(space.y-z.y),abs(space.x-0.5)<0.23 else {return nil}
        let fit=Self(pitch:(p.x-q.x)/9,home:a.x,lower:z.x,
                     height:min(344,max(224,((space.y-q.y)*428/0.487).rounded())),gap:0.011)
        return fit.valid ? fit : nil
    }
    func apply(_ spec:LayoutSpec)->LayoutSpec {
        guard valid,let page=spec.pages["letters"] else {return spec}
        var pages=spec.pages
        let keys=page.keys.map{ k -> KeySpec in
            guard k.id.hasPrefix("char_") || k.kind=="digit" || k.id=="shift" || k.id=="backspace" else {return k}
            var x:CGFloat
            var end:CGFloat
            if k.id=="shift" {x=0.008;end=lower-pitch/2}
            else if k.id=="backspace" {x=lower+6.5*pitch;end=0.992}
            else {
                let offset:CGFloat=k.cy<0.5 ? 0.5-4.5*pitch : k.cy<0.65 ? home : lower
                let index=page.keys.filter{$0.cy==k.cy && $0.kind==k.kind && $0.cx<k.cx}.count
                x=offset+(CGFloat(index)-0.5)*pitch
                end=x+pitch
            }
            return KeySpec(id:k.id,label:k.label,kind:k.kind,x:x+gap/2,y:k.y,w:end-x-gap,h:k.h,cx:(x+end)/2,cy:k.cy)
        }
        pages["letters"]=PageSpec(inferred:false,note:nil,keys:keys)
        return LayoutSpec(version:spec.version,referenceDevice:spec.referenceDevice,toolbarHeightRatio:spec.toolbarHeightRatio,toolbar:spec.toolbar,pages:pages)
    }
    var code:String {"GBFit-"+((try? JSONEncoder().encode(self)) ?? Data()).base64EncodedString()}
}
extension Profile {
    mutating func fit(_ geometry:ImportedGeometry){
        guard geometry.valid else {return}
        options.setup = .mine
        options.numberRow=true
        customKeys?["letters"]=nil
        self.geometry=geometry
        preset = .reference
        fine=Double(geometry.height)-280
    }
}
