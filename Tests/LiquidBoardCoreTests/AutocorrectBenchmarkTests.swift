import XCTest
@testable import LiquidBoardCore

final class AutocorrectBenchmarkTests: XCTestCase {
    func testOfflineBenchmarkMeetsPrecisionAndProtectedTokenTargets() {
        let suiteName = "LiquidBoardTest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let dict = DictionaryStore(defaults: defaults)
        let engine = OfflineAutocorrectEngine(dictionary: dict)

        let report = BenchmarkSuite.run(engine: engine)
        print("BENCHMARK: top1=\(report.top1Rate), top3=\(report.top3Recall), autoPrecision=\(report.autoPrecision), coverage=\(report.autoCoverage), protectedFalse=\(report.protectedFalseCorrections), avgMs=\(report.averageSuggestLatencyMs), baselineTop1=\(report.baselineTop1Rate)")

        XCTAssertGreaterThanOrEqual(report.autoPrecision, 0.97)
        XCTAssertEqual(report.protectedFalseCorrections, 0)
        XCTAssertGreaterThan(report.autoCoverage, 0.30)
        XCTAssertGreaterThanOrEqual(report.top1Rate, report.baselineTop1Rate)

        let tehDecision = engine.evaluateWordBoundary(token: "teh", boundaryString: " ", previousWord: "on")
        XCTAssertEqual(tehDecision.replacement, "the")

        let recieveDecision = engine.evaluateWordBoundary(token: "recieve", boundaryString: " ", previousWord: nil)
        XCTAssertEqual(recieveDecision.replacement, "receive")

        for clean in ["Ameerpet", "Sanathnagar", "haan", "yaar", "colour", "organise"] {
            let d = engine.evaluateWordBoundary(token: clean, boundaryString: " ", previousWord: "in")
            XCTAssertNil(d.replacement, "Should not auto-correct protected/valid token \(clean)")
        }
    }
}
