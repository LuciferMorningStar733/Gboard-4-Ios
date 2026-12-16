import XCTest
@testable import LiquidBoardCore

final class SwipeAndEditingTests: XCTestCase {
    func testSwipeDecoderDecodesPathAndRejectsShortTap() {
        let defaults = UserDefaults(suiteName: "SwipeTest.\(UUID().uuidString)")!
        let dict = DictionaryStore(defaults: defaults)
        let decoder = SwipeDecoder(dictionary: dict)

        func center(of ch: Character) -> CGPoint {
            let k = KeyboardLayoutSpec.lettersKeys.first { $0.output == String(ch) }!
            return CGPoint(x: k.frame.centerX, y: k.frame.centerY)
        }

        // Short tap/jiggle rejected
        let shortPath = [
            SwipePoint(location: center(of: "a"), timestamp: 0),
            SwipePoint(location: center(of: "a"), timestamp: 0.05)
        ]
        XCTAssertTrue(decoder.decode(normalizedPath: shortPath).isEmpty)

        // Swipe "the"
        let t = center(of: "t")
        let h = center(of: "h")
        let e = center(of: "e")
        let path = [
            SwipePoint(location: t, timestamp: 0.0),
            SwipePoint(location: CGPoint(x: (t.x + h.x)/2, y: (t.y + h.y)/2), timestamp: 0.05),
            SwipePoint(location: h, timestamp: 0.1),
            SwipePoint(location: CGPoint(x: (h.x + e.x)/2, y: (h.y + e.y)/2), timestamp: 0.15),
            SwipePoint(location: e, timestamp: 0.2)
        ]
        let decoded = decoder.decode(normalizedPath: path, previousWord: "on")
        XCTAssertTrue(decoded.contains { $0.word.lowercased() == "the" })
    }

    func testUndoRecordInvalidatedWhenCursorMoves() {
        let undo = UndoRecord(originalToken: "teh", replacedToken: "the", boundaryString: " ")
        XCTAssertTrue(undo.isValid(forBeforeCursor: "on the "))
        XCTAssertFalse(undo.isValid(forBeforeCursor: "on the way"))
        XCTAssertFalse(undo.isValid(forBeforeCursor: "completely different"))
    }

    func testPersonalDictionaryLearnPinAndReject() {
        let defaults = UserDefaults(suiteName: "PersonalDict.\(UUID().uuidString)")!
        let dict = DictionaryStore(defaults: defaults)
        let engine = OfflineAutocorrectEngine(dictionary: dict)

        dict.addOrPinWord("JubileeHills", pin: true)
        XCTAssertTrue(dict.isKnownWord("jubileehills"))

        dict.recordRejectedCorrection(typed: "teh", rejected: "the", learningEnabled: true)
        let d = engine.evaluateWordBoundary(token: "teh", boundaryString: " ", previousWord: nil)
        XCTAssertNil(d.replacement)
    }
}
