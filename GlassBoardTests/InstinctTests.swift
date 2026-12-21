import XCTest
@testable import GlassBoard

final class InstinctTests:XCTestCase {
    private func item(_ word:String,_ score:Float=0)->SuggestionItem {
        SuggestionItem(word:word,score:score,autoApply:false)
    }
    private var enabled:Profile {
        var p=Profile()
        p.options.revisit=true
        return p
    }
    private func pick(_ profile:Profile, _ gap:Float=0.2)->String? {
        SwipeReview.pick("make",[item("make"),item("major",-gap)],next:"breakthrough",profile:profile) {
            $0=="major breakthrough" ? 0.7 : 0
        }
    }
    func testReviewOffByDefault(){ XCTAssertNil(pick(Profile())) }
    func testReviewClearMargin(){ XCTAssertEqual(pick(enabled),"major") }
    func testReviewRejectsWideGap(){ XCTAssertNil(pick(enabled,0.65)) }
    func testReviewRequiresUndo(){
        var p=enabled;p.options.undo=false;XCTAssertNil(pick(p))
    }
    func testReviewHonoursCorrectionSwitch(){
        var p=enabled;p.correct=false;XCTAssertNil(pick(p))
    }
    func testReviewHonoursPinned(){
        var p=enabled;p.pins.insert("make");XCTAssertNil(pick(p))
    }
    func testReviewHonoursPersonal(){
        var p=enabled;p.words["make"]=4;XCTAssertNil(pick(p))
    }
    func testReviewHonoursRejection(){
        var p=enabled;p.rejected["make"]="major";XCTAssertNil(pick(p))
    }
    func testReviewProtectsShortcuts(){
        var p=enabled;p.shortcuts=["make":"makefile"];XCTAssertNil(pick(p))
    }
    func testReviewAvoidsTies(){
        XCTAssertNil(SwipeReview.pick("make",[item("make"),item("major"),item("made")],next:"breakthrough",profile:enabled){$0.hasPrefix("make ") ? 0:0.8})
    }
    func testReviewProtectsCasing(){
        XCTAssertNil(SwipeReview.pick("Make",[item("Make"),item("major")],next:"breakthrough",profile:enabled){$0.hasPrefix("Make ") ? 0:0.8})
    }
    func testReviewProtectsExistingContext(){
        XCTAssertNil(SwipeReview.pick("make",[item("make"),item("major")],next:"sense",profile:enabled){_ in 0.8})
    }
    func testReviewUsesProductionTable(){
        XCTAssertEqual(SwipeReview.pick("make",[item("make"),item("major",-0.15)],next:"breakthrough",profile:enabled),"major")
    }
    func testReviewRequiresSameInitial(){
        XCTAssertNil(SwipeReview.pick("make",[item("make"),item("the")],next:"breakthrough",profile:enabled){$0.hasPrefix("make ") ? 0:0.8})
    }
    func testRoutesRoundTrip(){
        var data=LocalCounts()
        data.routes=RouteCounts()
        data.routes?.add(98,samples:11,elapsed:8,missed:false)
        let result=LocalCounts.read(data.export)?.routes
        XCTAssertEqual(result?.neural,1)
        XCTAssertEqual(result?.sparse,1)
        XCTAssertEqual(result?.fast,1)
        XCTAssertEqual(result?.milliseconds,8)
    }
    func testImpossibleRouteCounts(){
        var data=LocalCounts()
        data.routes=RouteCounts()
        data.routes?.empty=3
        XCTAssertNil(LocalCounts.read(data.export))
    }
    func testRouteFailureCount(){
        var r=RouteCounts()
        r.add(0,samples:5,elapsed:1,missed:true)
        XCTAssertEqual(r.empty,1)
        XCTAssertEqual(r.neural,0)
    }
    func testRouteFiniteWindow(){
        var r=RouteCounts()
        r.total=1000000
        r.add(0,samples:20,elapsed:1,missed:false)
        XCTAssertEqual(r.total,1)
    }
    func testAxisNoiseDamping(){
        var cloud=TapCloud()
        for n in 0..<40 { cloud.add(TapPoint(id:"char_w",x:n%2==0 ? -0.5:0.5,y:0.2)) }
        XCTAssertLessThan(cloud.reliability(horizontal:true),cloud.reliability(horizontal:false))
    }
    func testStableAxis(){
        var cloud=TapCloud()
        for _ in 0..<40 {cloud.add(TapPoint(id:"char_e",x:0.2,y:0.2))}
        XCTAssertEqual(cloud.reliability(horizontal:true),1)
    }
    func testGestureOrdering(){
        XCTAssertGreaterThan(GlideIntent.score(230,5,8,0.2),GlideIntent.score(85,1.4,2,0.56))
    }
    func testDakhaniContinuation(){
        XCTAssertTrue(MixedWords.candidates("hau","mi").contains("miya"))
        XCTAssertTrue(MixedWords.preserves("ich",after:"idhar"))
    }
    func testHinglishBothSpellings(){
        for w in ["vaise","waise"] {XCTAssertTrue(MixedWords.candidates(w,"").contains("bhi"))}
    }
    func testPhraseRejectsSecrets(){
        let s=CursorStamp(id:UUID(),before:"password is private",after:"")
        XCTAssertNil(FixExcerpt.make(s,phrase:true))
    }
    func testPhraseRejectsIdentifier(){
        let s=CursorStamp(id:UUID(),before:"order 123",after:"")
        XCTAssertNil(FixExcerpt.make(s,phrase:true))
    }
}
