import XCTest
import UIKit
@testable import GlassBoard

final class KeyShapeTests:XCTestCase {
    @MainActor func testOldProfilesAndAllShapesRoundTripWithoutChangingThemeOrLearning() throws {
        let old=Options()
        XCTAssertNil(old.keyShape)
        XCTAssertEqual(old.shapeStyle,.classic)
        let bytes=try JSONEncoder().encode(old)
        let dictionary=try XCTUnwrap(JSONSerialization.jsonObject(with:bytes) as? [String:Any])
        XCTAssertNil(dictionary["keyShape"])
        XCTAssertEqual(try JSONDecoder().decode(Options.self,from:bytes),old)
        var future=dictionary
        future["keyShape"]="futureShape"
        let futureOption=try JSONDecoder().decode(Options.self,from:JSONSerialization.data(withJSONObject:future))
        XCTAssertEqual(futureOption.shapeStyle,.classic)
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let local=LocalProfile(defaults)
        local.value.theme = .ocean
        local.value.words=["hello":4]
        local.value.pins=["hello"]
        for style in KeyShapeStyle.allCases {
            local.value.options.shapeStyle=style
            XCTAssertEqual(LocalProfile(defaults).value.options.shapeStyle,style)
            XCTAssertEqual(try JSONDecoder().decode(Options.self,from:JSONEncoder().encode(local.value.options)).shapeStyle,style)
            let copied=StyleFile(local.value).code
            let restored=LocalProfile(defaults)
            XCTAssertTrue(restored.restoreSettings(copied))
            XCTAssertEqual(restored.value.options.shapeStyle,style)
            XCTAssertEqual(restored.value.theme,.ocean)
            XCTAssertEqual(restored.value.words,["hello":4])
            XCTAssertEqual(restored.value.pins,["hello"])
        }
        local.value.options.shapeStyle = .circle
        local.value.resetStyle()
        XCTAssertEqual(local.value.options.shapeStyle,.classic)
        XCTAssertNil(local.value.options.keyShape)
    }

    @MainActor func testActualKeycapDrawsSixDistinctSilhouettesAndCachesPaths() throws {
        let spec=LayoutSpec.loadBundled()
        let key=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="char_q"})
        let palette=KeycapPalette.resolved(theme:.dark,strength:0)
        let cap=KeycapView(frame:CGRect(x:0,y:0,width:34,height:43))
        cap.finish(amount:0,light:false)
        let format=UIGraphicsImageRendererFormat()
        format.scale=2;format.opaque=false
        let renderer=UIGraphicsImageRenderer(size:cap.bounds.size,format:format)
        var artwork=Set<Data>(),pathSignatures=Set<String>()
        XCTAssertEqual(KeyShapeStyle.allCases.count,6)
        for style in KeyShapeStyle.allCases {
            cap.options.shapeStyle=style
            cap.configure(key,display:"q",shift:0,palette:palette)
            let outline=try XCTUnwrap(cap.artworkOutline)
            XCTAssertTrue(cap.bounds.contains(outline.rect))
            XCTAssertEqual(outline.rect.midX,cap.bounds.midX,accuracy:0.001)
            XCTAssertEqual(outline.rect.midY,cap.bounds.midY,accuracy:0.001)
            let image=renderer.image{cap.drawPill(in:$0.cgContext)}
            artwork.insert(try XCTUnwrap(image.pngData()))
            let path=try XCTUnwrap(cap.feedbackPath)
            if style != .classic {
                XCTAssertEqual(path.boundingBoxOfPath,try XCTUnwrap(cap.testArtworkPath).boundingBoxOfPath)
            }
            pathSignatures.insert("\(outline.rect.width)/\(outline.rect.height)/\(outline.radius)/\(outline.ellipse)")
            let identity=try XCTUnwrap(cap.testArtworkIdentity)
            cap.configure(key,display:"Q",shift:1,palette:palette)
            XCTAssertEqual(cap.testArtworkIdentity,identity,"Shift/theme changes should reuse the cached drawing path")
        }
        XCTAssertEqual(pathSignatures.count,6)
        XCTAssertEqual(artwork.count,6,"Verify six visible fills from the actual UIKit drawing entry point")
        let space=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="space"})
        cap.frame=CGRect(x:0,y:0,width:152,height:36)
        for style in KeyShapeStyle.allCases {
            cap.options.shapeStyle=style
            cap.configure(space,display:" ",shift:0,palette:palette)
            XCTAssertEqual(cap.artworkOutline?.rect,cap.bounds,"Wide Space must keep its full visual width")
        }
    }

    @MainActor func testShapeNeverMovesHitTargetsAccessibilityOrLayoutAcrossPages() throws {
        let spec=LayoutSpec.loadBundled()
        let canvas=KeyboardCanvasView(spec:spec)
        for size in [CGSize(width:390,height:248),CGSize(width:428,height:280),CGSize(width:700,height:210)] {
            canvas.frame=CGRect(origin:.zero,size:size)
            for page in KeyboardPage.allCases {
                canvas.page=page
                canvas.options.shapeStyle = .classic
                canvas.layoutSubviews()
                let keys=spec.keys(for:page)
                let offsets:[CGFloat]=[0.09,0.5,0.91]
                let samples=keys.flatMap{key in
                    let r=key.rect(in:canvas.bounds)
                    return offsets.flatMap{x in offsets.map{y in CGPoint(x:r.minX+r.width*x,y:r.minY+r.height*y)}}
                }
                let hits=samples.map{canvas.keyAt(point:$0)?.id}
                let names=(canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}.map{$0.accessibilityLabel}
                let frames=(canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}.map{$0.accessibilityFrameInContainerSpace}
                for style in KeyShapeStyle.allCases {
                    canvas.options.shapeStyle=style
                    canvas.layoutSubviews()
                    XCTAssertEqual(samples.map{canvas.keyAt(point:$0)?.id},hits)
                    let elements=(canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}
                    XCTAssertEqual(elements.map{$0.accessibilityLabel},names)
                    let actualFrames=elements.map{$0.accessibilityFrameInContainerSpace}
                    XCTAssertEqual(actualFrames.count,frames.count)
                    for (a,b) in zip(actualFrames,frames) {
                        XCTAssertEqual(a.origin.x,b.origin.x,accuracy:0.001)
                        XCTAssertEqual(a.origin.y,b.origin.y,accuracy:0.001)
                        XCTAssertEqual(a.size.width,b.size.width,accuracy:0.001)
                        XCTAssertEqual(a.size.height,b.size.height,accuracy:0.001)
                    }
                    let caps=canvas.subviews.compactMap{$0 as? KeycapView}.filter{!$0.isHidden}
                    let expectedRects=keys.map{$0.rect(in:canvas.bounds)}
                    XCTAssertEqual(caps.count,expectedRects.count)
                    for (cap,expected) in zip(caps,expectedRects) {
                        XCTAssertEqual(cap.frame.origin.x,expected.origin.x,accuracy:0.001)
                        XCTAssertEqual(cap.frame.origin.y,expected.origin.y,accuracy:0.001)
                        XCTAssertEqual(cap.frame.size.width,expected.size.width,accuracy:0.001)
                        XCTAssertEqual(cap.frame.size.height,expected.size.height,accuracy:0.001)
                    }
                    for cap in caps {
                        let outline=try XCTUnwrap(cap.artworkOutline)
                        XCTAssertTrue(cap.bounds.contains(outline.rect))
                        XCTAssertTrue(cap.bounds.contains(cap.title.frame))
                    }
                }
            }
        }
    }
}

extension KeyShapeTests {
    @MainActor func testShapeDoesNotChangeSeededAdaptiveHitsOrSwipeIntent() throws {
        let original=Metrics.shared.value
        defer{Metrics.shared.value=original}
        var learned=LocalCounts()
        learned.accept(Array(repeating:TapPoint(id:"char_w",x:0.3,y:0),count:35))
        Metrics.shared.value=try XCTUnwrap(LocalCounts.read(learned.export))
        let spec=LayoutSpec.loadBundled(),canvas=KeyboardCanvasView(spec:spec)
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        canvas.options.adapt=true
        let keys=spec.keys(for:.letters)
        let e=try XCTUnwrap(keys.first{$0.id=="char_e"}),y=try XCTUnwrap(keys.first{$0.id=="char_y"})
        let er=e.rect(in:canvas.bounds),yr=y.rect(in:canvas.bounds)
        let edge=CGPoint(x:er.minX+1,y:er.midY),center=CGPoint(x:yr.midX,y:yr.midY)
        let route=try ["q","e","t","u"].map { id in try XCTUnwrap(keys.first{$0.id=="char_"+id}) }
        let path=route.enumerated().map { i,k in
            CGPoint(x:k.cx+CGFloat(i%2==0 ? 0.009 : -0.009),y:k.cy+CGFloat(i%2==0 ? -0.012 : 0.012))
        }
        canvas.options.shapeStyle = .classic;canvas.layoutSubviews()
        let baseline=[canvas.calibrated(edge)?.id,canvas.calibrated(center)?.id]
        XCTAssertEqual(baseline,["char_w","char_y"])
        let intent=[88.0,540.0].flatMap{ ms in [false,true].map{ burst in
            canvas.isSwipe(path,durationMs:ms,multi:false,key:route[0],burst:burst)
        }}
        XCTAssertEqual(intent,[true,true,true,true])
        for style in KeyShapeStyle.allCases {
            canvas.options.shapeStyle=style;canvas.layoutSubviews()
            XCTAssertEqual([canvas.calibrated(edge)?.id,canvas.calibrated(center)?.id],baseline)
            XCTAssertEqual([88.0,540.0].flatMap{ms in [false,true].map{burst in
                canvas.isSwipe(path,durationMs:ms,multi:false,key:route[0],burst:burst)
            }},intent)
        }
    }
}
