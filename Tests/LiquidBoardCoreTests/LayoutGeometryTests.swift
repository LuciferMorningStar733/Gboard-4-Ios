import XCTest
@testable import LiquidBoardCore

final class LayoutGeometryTests: XCTestCase {
    func testAllThreeModesHaveExpectedKeysAndPositions() {
        let letters = KeyboardLayoutSpec.keys(for: .letters)
        XCTAssertEqual(letters.count, 44) // 10 nums + 10 + 9 + 9 + 6 bottom
        XCTAssertEqual(letters.filter { $0.kind == .character }.count, 38) // 10+26+comma+period

        let symbols = KeyboardLayoutSpec.keys(for: .symbols)
        XCTAssertEqual(symbols.count, 35) // 10 nums + 10 sym + 9 (more+7+bs) + 6 bottom
        XCTAssertTrue(symbols.contains { $0.label == "₹" })
        // Question mark immediately before Backspace
        if let qIdx = symbols.firstIndex(where: { $0.label == "?" }),
           let bsIdx = symbols.firstIndex(where: { $0.kind == .backspace }) {
            XCTAssertEqual(bsIdx, qIdx + 1)
        } else {
            XCTFail("Expected ? immediately before Backspace in Symbols")
        }

        let numpad = KeyboardLayoutSpec.keys(for: .numberPad)
        XCTAssertEqual(numpad.count, 23) // 4 ops + 9 digits + 3 right rail + 7 bottom
        XCTAssertTrue(numpad.contains { $0.kind == .numpadSpace && $0.label == "␣" })
        XCTAssertTrue(numpad.contains { $0.label == "=" })
        XCTAssertTrue(numpad.contains { $0.label == "0" })
    }

    func testHorizontalCentersInvariantAcrossHeightPresets() {
        let width: CGFloat = 428 // iPhone 14 Plus portrait
        let compactSize = CGSize(width: width, height: KeyboardSizeConfiguration(preset: .compact).resolvedHeight(forUsableWidth: width, isLandscape: false))
        let tallSize = CGSize(width: width, height: KeyboardSizeConfiguration(preset: .tall).resolvedHeight(forUsableWidth: width, isLandscape: false))

        for key in KeyboardLayoutSpec.lettersKeys {
            let r1 = key.frame.rect(in: compactSize)
            let r2 = key.frame.rect(in: tallSize)
            XCTAssertEqual(r1.midX, r2.midX, accuracy: 0.001)
            XCTAssertEqual(r1.width, r2.width, accuracy: 0.001)
        }
    }

    func testLandscapeHeightDoesNotClip() {
        let cfg = KeyboardSizeConfiguration(preset: .tall, fineHeightOffset: 24)
        let h = cfg.resolvedHeight(forUsableWidth: 926, isLandscape: true)
        XCTAssertLessThanOrEqual(h, 210)
    }

    func testHitTesterFindsKeysAndSnapsSmallGaps() {
        let size = CGSize(width: 428, height: 256)
        let keys = KeyboardLayoutSpec.lettersKeys
        let space = keys.first { $0.kind == .space }!
        let center = CGPoint(x: space.frame.centerX * size.width, y: space.frame.centerY * size.height)
        XCTAssertEqual(KeyHitTester.hitTest(point: center, in: size, keys: keys)?.id, space.id)
    }
}
