import XCTest
import CoreGraphics
@testable import GlassBoard

final class BridgeSafetyTests:XCTestCase {
    func testNativeCandidateCannotTruncateMultibyteLiteral(){
        let engine=OfflineEngineWrapper()
        let raw=String(repeating:"漢",count:20)+"éé"
        XCTAssertEqual(raw.count,22)
        XCTAssertEqual(raw.utf8.count,64)
        XCTAssertTrue(engine.suggestSync(token:raw).isEmpty)
        XCTAssertNil(engine.boundaryCandidate(token:raw,previous:""))
        let exactly=String(repeating:"漢",count:21)
        XCTAssertEqual(exactly.utf8.count,63)
        let complete=engine.suggestSync(token:exactly).first
        XCTAssertEqual(complete?.word,exactly)
        XCTAssertEqual(complete?.autoApply,false)
        XCTAssertEqual(engine.suggestSync(token:"teh",prevWord:"on").first?.word,"the")
    }

    func testEmbeddedNulCannotBecomeNativePrefix(){
        let engine=OfflineEngineWrapper()
        let raw="teh\u{0}foo"
        XCTAssertTrue(engine.suggestSync(token:raw,prevWord:"on").isEmpty)
        XCTAssertNil(engine.boundaryCandidate(token:raw,previous:"on"))
        XCTAssertTrue(engine.isProtectedToken(raw))
        XCTAssertTrue(engine.suggestSync(token:"teh",prevWord:"on\u{0}foo").isEmpty)
        XCTAssertTrue(engine.decodeSwipeSync(points:[CGPoint(x:0.1,y:0.2),CGPoint(x:0.3,y:0.4),CGPoint(x:0.6,y:0.5)],durationMs:170,prevWord:"on\u{0}foo").isEmpty)
        XCTAssertEqual(engine.suggestSync(token:"teh",prevWord:"on").first?.word,"the")
    }
}
