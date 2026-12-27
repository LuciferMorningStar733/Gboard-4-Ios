import XCTest
import UIKit
@testable import GlassBoard

final class BoundaryWidthTests:XCTestCase {
    @MainActor func testUncachedBoundaryUsesSameDecisionAsVisibleRanking() async throws {
        let worker=OfflineEngineWrapper()
        _ = worker.suggestSync(token:"ready")
        // Frozen, off-centre source-pair inputs that reproduced divergent
        // maxOut=1 and maxOut=3 commit decisions in the native engine.
        let cases:[(String,String,[(Double,Double)])]=[
            ("they checked","accedent",[(0.0906037614,0.552371085),(0.400531441,0.73858434),(0.423761994,0.768057346),(0.264258295,0.401120752),(0.281962097,0.615154505),(0.222974837,0.423534364),(0.717205524,0.779112697),(0.428884178,0.421504557)]),
            ("without any","responsize",[(0.360595763,0.392699212),(0.2255992,0.414095908),(0.230987594,0.60728246),(0.961096168,0.391540021),(0.853510737,0.408052206),(0.669279158,0.782875121),(0.227936402,0.528771996),(0.757340431,0.383610219),(0.230198652,0.73456943),(0.235545158,0.421965003)]),
            ("without any","permanant",[(0.930821359,0.371962577),(0.285039276,0.368493527),(0.384640962,0.377092928),(0.80319798,0.720259368),(0.117716119,0.58185488),(0.666471422,0.734141111),(0.131487802,0.57214886),(0.689493656,0.719926715),(0.429782361,0.456305742)])
        ]
        for (context,raw,pairs) in cases {
            let taps=pairs.map{CGPoint(x:$0.0,y:$0.1)}
            let ready=expectation(description:"canonical width-three "+raw)
            var expected:String?
            worker.suggestAsync(token:raw,prevWord:context,points:taps){items in
                if let first=items.first,first.autoApply{expected=first.word}
                ready.fulfill()
            }
            await fulfillment(of:[ready],timeout:3)
            XCTAssertNil(expected,"Frozen width-three reference "+raw)
            let cached=worker.boundaryCandidate(token:raw,previous:context,points:taps)?.word
            let uncached=worker.boundaryCandidate(token:raw,previous:context,points:taps)?.word
            XCTAssertEqual(cached,expected,raw)
            XCTAssertEqual(uncached,expected,raw)
        }
    }
}
