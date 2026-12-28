import XCTest
import UIKit
@testable import GlassBoard

final class EarlyBoundaryCacheTests:XCTestCase {
    @MainActor func testPrimaryRankIsReadyBeforeOptionalManualJoinAndSpaceConsumesIt() async {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        let raw="recieve",context="did"
        let expected=worker.suggestSync(token:raw,prevWord:context).first
        XCTAssertEqual(expected?.word,"receive")
        XCTAssertEqual(expected?.autoApply,true)
        let entered=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        worker.holdNextJoinForTest(entered:entered,release:release)
        var stale=false
        worker.suggestAsync(token:raw,prevWord:context,joinLeft:"did"){_ in stale=true}
        let reached=entered.wait(timeout:.now()+1)
        XCTAssertEqual(reached,.success)
        XCTAssertTrue(worker.hasReadyBoundaryForTest(token:raw,previous:context))
        let actual=worker.boundaryCandidate(token:raw,previous:context)
        XCTAssertEqual(actual?.word,expected?.word)
        XCTAssertEqual(actual?.score,expected?.score)
        XCTAssertFalse(worker.hasReadyBoundaryForTest(token:raw,previous:context))
        release.signal()
        _ = worker.suggestSync(token:"ready")
        try? await Task.sleep(nanoseconds:20_000_000)
        XCTAssertFalse(stale,"Space consumed the revision; joined callback must not reappear")
        XCTAssertFalse(worker.hasReadyBoundaryForTest(token:raw,previous:context))
    }

    @MainActor func testPendingSettingsMutationInvalidatesEarlyAutomaticDecision() async {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        let entered=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        worker.holdNextJoinForTest(entered:entered,release:release)
        var stale=false
        worker.suggestAsync(token:"recieve",prevWord:"did",joinLeft:"did"){_ in stale=true}
        XCTAssertEqual(entered.wait(timeout:.now()+1),.success)
        XCTAssertTrue(worker.hasReadyBoundaryForTest(token:"recieve",previous:"did"))
        worker.setFlags(autocorrect:false,swipe:true,learning:true)
        XCTAssertFalse(worker.hasReadyBoundaryForTest(token:"recieve",previous:"did"))
        XCTAssertNil(worker.boundaryCandidate(token:"recieve",previous:"did"))
        release.signal()
        _ = worker.suggestSync(token:"ready")
        try? await Task.sleep(nanoseconds:20_000_000)
        XCTAssertFalse(stale)
        XCTAssertNil(worker.boundaryCandidate(token:"recieve",previous:"did"))
    }
}

extension EarlyBoundaryCacheTests {
    @MainActor func testPrimaryLiteralIsReadyBeforeOptionalGapSeamAndSpaceConsumesIt() async throws {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        worker.setFlags(autocorrect:true,swipe:true,learning:false)
        let raw="howbare",keys=LayoutSpec.loadBundled().keys(for:.letters)
        var points=[CGPoint]()
        for (i,c) in raw.enumerated() {
            let key=try XCTUnwrap(keys.first{$0.id=="char_"+String(c)})
            points.append(CGPoint(x:key.cx,y:i==3 ? 0.805 : key.cy))
        }
        let expected=worker.suggestSync(token:raw,prevWord:"",points:points).first
        XCTAssertNotNil(expected)
        XCTAssertNotEqual(expected?.autoApply,true)
        let entered=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        worker.holdNextGapSeamForTest(entered:entered,release:release)
        var stale=false
        worker.suggestAsync(token:raw,prevWord:"",points:points,gapSeamMask:UInt32(1)<<3){_ in stale=true}
        XCTAssertEqual(entered.wait(timeout:.now()+1),.success)
        XCTAssertTrue(worker.hasReadyBoundaryForTest(token:raw,previous:"",points:points))
        XCTAssertNil(worker.boundaryCandidate(token:raw,previous:"",points:points))
        XCTAssertFalse(worker.hasReadyBoundaryForTest(token:raw,previous:"",points:points))
        release.signal()
        _ = worker.suggestSync(token:"ready")
        try await Task.sleep(nanoseconds:20_000_000)
        XCTAssertFalse(stale,"Space consumed the revision; gap seam must not reappear")
    }
}
