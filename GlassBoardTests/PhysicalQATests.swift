import XCTest
import Foundation
@testable import GlassBoard

final class PhysicalQATests:XCTestCase {
    func testCalibrationRequiresRawAndBoundary() {
        let control=PhysicalQA.controls[0]
        var trial=PhysicalQA.Trial(control:control)
        trial.observe("mesa")
        trial.observe(control.raw)
        XCTAssertTrue(trial.armed)
        XCTAssertNil(trial.result(control.raw))
        trial.observe(control.raw+" ")
        // A delayed host correction after the boundary is allowed.
        trial.observe(control.target+" ")
        XCTAssertEqual(trial.result(control.target+" "),.repaired)
        XCTAssertEqual(trial.result(control.raw+" "),.unchanged)
        XCTAssertEqual(trial.result("missage "),.different)
    }
    func testCalibrationRejectsSkippedRawAndManualPreboundaryEdits() {
        let control=PhysicalQA.controls[0]
        var skipped=PhysicalQA.Trial(control:control)
        skipped.observe(control.target+" ")
        XCTAssertTrue(skipped.invalid)
        XCTAssertNil(skipped.result(control.target+" "))
        var edited=PhysicalQA.Trial(control:control)
        edited.observe(control.raw)
        edited.observe(control.target)
        edited.observe(control.target+" ")
        XCTAssertTrue(edited.invalid)
        XCTAssertNil(edited.result(control.target+" "))
    }
    func testCalibrationRejectsExtraOrMissingBoundary() {
        let control=PhysicalQA.controls[0]
        var extra=PhysicalQA.Trial(control:control)
        extra.observe(control.raw)
        extra.observe(control.raw+" ")
        extra.observe(control.target+"  ")
        XCTAssertTrue(extra.invalid)
        XCTAssertNil(extra.result(control.target+" "))
        var missing=PhysicalQA.Trial(control:control)
        missing.observe(control.raw)
        missing.observe(control.raw+" ")
        missing.observe(control.target)
        XCTAssertTrue(missing.invalid)
        XCTAssertNil(missing.result(control.target))
    }
    func testCalibrationStrictFirstThreeAndTwelveOfFifteen() {
        let repaired=PhysicalQA.Outcome.repaired,unchanged=PhysicalQA.Outcome.unchanged
        XCTAssertEqual(PhysicalQA.controls.count,15)
        XCTAssertEqual(PhysicalQA.controls.prefix(3).map(\.raw),["mesage","setings","corection"])
        XCTAssertTrue(PhysicalQA.calibrationPass(Array(repeating:repaired,count:12)+Array(repeating:unchanged,count:3)))
        XCTAssertFalse(PhysicalQA.calibrationPass([unchanged]+Array(repeating:repaired,count:14)))
        XCTAssertFalse(PhysicalQA.calibrationPass(Array(repeating:repaired,count:11)+Array(repeating:unchanged,count:4)))
        XCTAssertFalse(PhysicalQA.calibrationPass(Array(repeating:repaired,count:14)))
    }
    func testPracticeMetricsExactAndErrors() throws {
        let p=PhysicalQA.Prompt(id:"unit",category:"test",text:"hello world")
        let exact=try XCTUnwrap(PhysicalQA.score(p,text:p.text,seconds:2))
        XCTAssertEqual(exact.targetCharacters,11)
        XCTAssertEqual(exact.typedCharacters,11)
        XCTAssertEqual(exact.characterEdits,0)
        XCTAssertEqual(exact.wordEdits,0)
        XCTAssertEqual(exact.wpm,66,accuracy:0.001)
        XCTAssertTrue(exact.exact)
        let miss=try XCTUnwrap(PhysicalQA.score(p,text:"helo world",seconds:2))
        XCTAssertEqual(miss.characterEdits,1)
        XCTAssertEqual(miss.wordEdits,1)
        XCTAssertFalse(miss.exact)
        XCTAssertEqual(PhysicalQA.editDistance(Array("abc"),Array("acb")),2)
        XCTAssertEqual(PhysicalQA.editDistance([Character](),Array("abc")),3)
    }
    func testPracticeUnicodeAndPrivacyBoundaries() throws {
        let p=PhysicalQA.Prompt(id:"unicode",category:"symbols",text:"₹50 🙂")
        let r=try XCTUnwrap(PhysicalQA.score(p,text:"₹50 🙃",seconds:1.5))
        XCTAssertEqual(r.targetCharacters,5)
        XCTAssertEqual(r.characterEdits,1)
        XCTAssertNil(PhysicalQA.score(p,text:"",seconds:2))
        XCTAssertNil(PhysicalQA.score(p,text:"₹50 🙂",seconds:0.1))
        XCTAssertNil(PhysicalQA.score(p,text:String(repeating:"x",count:513),seconds:2))
        XCTAssertNil(PhysicalQA.score(p,text:"₹50 🙂",seconds:Double.nan))
        let serialized=String(decoding:try JSONEncoder().encode(r),as:UTF8.self)
        XCTAssertFalse(serialized.contains("₹"))
        XCTAssertFalse(serialized.contains("🙃"))
        XCTAssertTrue(serialized.contains("characterEdits"))
        XCTAssertEqual(Set(PhysicalQA.prompts.map(\.id)).count,PhysicalQA.prompts.count)
    }
    func testUnfinishedCalibrationCannotScoreAfterInterruption(){
        let control=PhysicalQA.controls[0]
        var trial=PhysicalQA.Trial(control:control)
        trial.observe(control.raw)
        XCTAssertTrue(trial.armed)
        trial.interrupt()
        trial.observe(control.target+" ")
        XCTAssertTrue(trial.invalid)
        XCTAssertNil(trial.result(control.target+" "))
        var delayed=PhysicalQA.Trial(control:control)
        delayed.observe(control.raw)
        delayed.observe(control.target+" ")
        XCTAssertNotNil(delayed.result(control.target+" "))
        delayed.interrupt()
        XCTAssertNil(delayed.result(control.target+" "))
    }
}
