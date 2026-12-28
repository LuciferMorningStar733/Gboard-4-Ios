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
