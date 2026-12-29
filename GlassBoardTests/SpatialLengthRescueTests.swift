import XCTest
import UIKit
@testable import GlassBoard

final class SpatialLengthRescueTests: XCTestCase {
    private let cases: [(String,String,String,[(Double,Double)])] = [
        ("use the","fiives","fives",[(0.405964,0.574932),(0.761403,0.371252),(0.740308,0.419223),(0.469776,0.726709),(0.243489,0.375971),(0.169557,0.563136)]),
        ("use the","postponng","postponing",[(0.977443,0.392485),(0.853784,0.393272),(0.195016,0.596165),(0.417339,0.442029),(0.973079,0.333505),(0.881425,0.353951),(0.729461,0.679524),(0.727279,0.696039),(0.483070,0.612680)]),
        ("use the","concpts","concepts",[(0.393399,0.732214),(0.842145,0.394845),(0.730188,0.706262),(0.402855,0.733786),(0.975261,0.402709),(0.450800,0.394058),(0.205200,0.571000)]),
        ("use the","brwsing","browsing",[(0.584707,0.700757),(0.352600,0.413718),(0.164929,0.390126),(0.211019,0.558417),(0.720668,0.390126),(0.697455,0.740078),(0.474341,0.603243)]),
        ("please send","fetchng","fetching",[(0.386324,0.569427),(0.263129,0.428660),(0.440616,0.402709),(0.386124,0.699971),(0.585634,0.552126),(0.679270,0.758951),(0.474341,0.603243)]),
    ]
    @MainActor func testPhysicalLengthRescueAndBoundaryParity() async throws {
        let worker = OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        for (context,raw,target,pairs) in cases {
            let taps = pairs.map { CGPoint(x:$0.0,y:$0.1) }
            let arrived = expectation(description: "length rescue " + raw)
            worker.suggestAsync(token:raw,prevWord:context,points:taps) { items in
                XCTAssertEqual(items.first?.word,target,raw)
                XCTAssertTrue(items.first?.autoApply == true,raw)
                arrived.fulfill()
            }
            await fulfillment(of:[arrived],timeout:5)
            XCTAssertEqual(worker.boundaryCandidate(token:raw,previous:context,points:taps)?.word,target)
            XCTAssertEqual(worker.boundaryCandidate(token:raw,previous:context,points:taps)?.word,target)
        }
        let (context,raw,target,pairs) = cases[0]
        let taps = pairs.map { CGPoint(x:$0.0,y:$0.1) }
        XCTAssertNil(worker.boundaryCandidate(token:raw,previous:context))
        worker.trimMemory()
        _ = worker.suggestSync(token:"ready")
        XCTAssertEqual(worker.boundaryCandidate(token:raw,previous:context,points:taps)?.word,target)
        worker.setFlags(autocorrect:false,swipe:true,learning:true)
        _ = worker.suggestSync(token:"ready")
        XCTAssertNil(worker.boundaryCandidate(token:raw,previous:context,points:taps))
        worker.setFlags(autocorrect:true,swipe:true,learning:true)
        worker.addPersonalWord(raw,pinned:true)
        _ = worker.suggestSync(token:"ready")
        XCTAssertNil(worker.boundaryCandidate(token:raw,previous:context,points:taps))
        worker.removePersonalWord(raw)
        worker.recordRejection(typed:raw,rejectedCorrection:target)
        _ = worker.suggestSync(token:"ready")
        XCTAssertNil(worker.boundaryCandidate(token:raw,previous:context,points:taps))
    }

    // The actual wrapper can run the strip lookup on its worker at the
    // same time as the immediate space-boundary lookup. Repeatedly trim
    // between pairs so both can encounter the lazy mapped model cold.
    @MainActor func testConcurrentColdStripAndBoundaryKeepOwningSnapshots() {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        for i in 0..<180 {
            worker.trimMemory()
            _ = worker.suggestSync(token:"ready")
            let (context,raw,target,pairs)=cases[i % cases.count]
            let taps=pairs.map { CGPoint(x:$0.0,y:$0.1) }
            let lock=NSLock()
            var matches=[Bool]()
            DispatchQueue.concurrentPerform(iterations:2) { lane in
                let item=lane==0
                    ? worker.suggestSync(token:raw,prevWord:context,points:taps).first
                    : worker.boundaryCandidate(token:raw,previous:context,points:taps)
                lock.lock()
                matches.append(item?.word==target && item?.autoApply==true)
                lock.unlock()
            }
            XCTAssertEqual(matches,[true,true],"round \(i) \(raw)")
        }
    }

    // The phone preset expands the normalized letter rows when it removes
    // the number row. The same key-relative contact must not lose its native
    // correction merely because that vertical scale changed. Exercise the
    // actual Profile layout and Swift wrapper, not a private C++ helper.
    @MainActor func testNumberRowCollapsePreservesTapCorrectionGeometry() throws {
        let spec=LayoutSpec.loadBundled()
        var profile=Profile()
        profile.learn=false
        profile.options.numberRow=true
        let canonical=profile.layout(spec).keys(for:.letters)
        profile.options.numberRow=false
        let collapsed=profile.layout(spec).keys(for:.letters)
        let top=try XCTUnwrap(canonical.filter{$0.kind != "digit"}.map(\.y).min())
        let scale=(1-0.18)/(1-top)
        XCTAssertEqual(top,0.34,accuracy:0.00001)
        XCTAssertFalse(collapsed.contains{$0.kind == "digit"})
        for key in canonical where key.id.hasPrefix("char_") {
            let moved=try XCTUnwrap(collapsed.first{$0.id==key.id})
            XCTAssertEqual(moved.cx,key.cx,accuracy:0.00001)
            XCTAssertEqual(moved.cy,0.18+(key.cy-top)*scale,accuracy:0.00001)
        }
        let worker=OfflineEngineWrapper()
        worker.configure(profile)
        worker.setLetterCenters(canonical)
        _ = worker.suggestSync(token:"ready")
        var fixtures=cases.map{($0.0,$0.1,$0.2,$0.3.map{CGPoint(x:$0.0,y:$0.1)})}
        for (context,raw,target) in [("the","environmnt","environment"),("a","mesage","message"),("he","hasnt","hasn't"),("it","isnt","isn't"),("it","wasnt","wasn't"),("please","contact","contact"),("the","terminal","terminal")] {
            let taps=try raw.map{ch -> CGPoint in
                let key=try XCTUnwrap(canonical.first{$0.id=="char_"+String(ch)})
                return CGPoint(x:key.cx,y:key.cy)
            }
            fixtures.append((context,raw,target,taps))
        }
        // Fixed synthetic cross-row stress grid. No source-corpus words or
        // observed results select the individual contacts: test every nearby
        // adjacent-row alternative for all ten predeclared ordinary words.
        let letters=canonical.filter{$0.id.hasPrefix("char_")}.sorted{$0.id<$1.id}
        for word in ["environment","message","settings","because","development","without","tomorrow","perfect","typing","confirmed"] {
            let chars=Array(word)
            let centres=try chars.map{ch in try XCTUnwrap(letters.first{$0.id=="char_"+String(ch)})}
            for (i,intended) in centres.enumerated() {
                for other in letters where abs(other.cy-intended.cy)>0.1 && abs(other.cy-intended.cy)<0.17 && abs(other.cx-intended.cx)<0.06 {
                    var raw=chars
                    raw[i]=try XCTUnwrap(other.label.first)
                    var points=centres.map{CGPoint(x:$0.cx,y:$0.cy)}
                    points[i]=CGPoint(x:0.55*other.cx+0.45*intended.cx,y:0.55*other.cy+0.45*intended.cy)
                    fixtures.append(("the",String(raw),word,points))
                }
            }
        }
        XCTAssertEqual(fixtures.count,166)
        func rank(_ keys:[KeySpec],collapsedLayout:Bool)->[(String?,[String])] {
            worker.setLetterCenters(keys)
            return fixtures.map{ fixture in
                let (context,raw,_,taps)=fixture
                let points=collapsedLayout ? taps.map{CGPoint(x:$0.x,y:0.18+($0.y-top)*scale)} : taps
                let visible=worker.suggestSync(token:raw,prevWord:context,points:points)
                let boundary=worker.boundaryCandidate(token:raw,previous:context,points:points)?.word
                return (boundary,visible.map{"\($0.word)|\($0.autoApply)"})
            }
        }
        let base=rank(canonical,collapsedLayout:false)
        let phone=rank(collapsed,collapsedLayout:true)
        let restored=rank(canonical,collapsedLayout:false)
        for i in fixtures.indices {
            let raw=fixtures[i].1
            XCTAssertEqual(phone[i].0,base[i].0,raw)
            XCTAssertEqual(phone[i].1,base[i].1,raw)
            XCTAssertEqual(restored[i].0,base[i].0,raw)
            XCTAssertEqual(restored[i].1,base[i].1,raw)
            if i<cases.count { XCTAssertEqual(base[i].0,fixtures[i].2,raw) }
        }
    }

    @MainActor func testMissingLengthModelFailsClosed() throws {
        let root = try XCTUnwrap(Bundle.main.builtInPlugInsURL).appendingPathComponent("GlassBoardKeyboard.appex")
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:temp) }
        for name in ["lexicon_en_in.tsv","dialogue.tsv","deletes.gbidx"] {
            try FileManager.default.copyItem(at:root.appendingPathComponent(name),to:temp.appendingPathComponent(name))
        }
        let worker = OfflineEngineWrapper(lexiconPath:temp.appendingPathComponent("lexicon_en_in.tsv").path)
        _ = worker.suggestSync(token:"ready")
        for (context,raw,_,pairs) in cases {
            let taps = pairs.map { CGPoint(x:$0.0,y:$0.1) }
            XCTAssertNil(worker.boundaryCandidate(token:raw,previous:context,points:taps))
        }
    }
}
