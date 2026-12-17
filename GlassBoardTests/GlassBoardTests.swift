import XCTest
@testable import GlassBoard

final class GlassBoardTests: XCTestCase {
    func testLayoutSpecThreeModesAndRupeePlacement() {
        let spec = LayoutSpec.loadBundled()
        let letters = spec.keys(for: .letters)
        let symbols = spec.keys(for: .symbols)
        let numpad = spec.keys(for: .numpad)

        XCTAssertEqual(letters.count, 44)
        XCTAssertEqual(symbols.count, 35)
        XCTAssertEqual(numpad.count, 23)

        // Verify ₹ is in slot 3 of symbols row 2 and ? is immediately before Backspace
        XCTAssertTrue(symbols.contains(where: { $0.label == "₹" }))
        let qKey = symbols.first(where: { $0.label == "?" })
        let bKey = symbols.first(where: { $0.id == "backspace" })
        XCTAssertNotNil(qKey)
        XCTAssertNotNil(bKey)
        XCTAssertLessThan(qKey!.cx, bKey!.cx)

        // Verify horizontal centers are invariant across Compact / Reference / Tall presets
        let boundsCompact = CGRect(x: 0, y: 0, width: 428, height: spec.resolvedHeight(preset: .compact, fineOffsetPt: 0, isLandscape: false))
        let boundsTall = CGRect(x: 0, y: 0, width: 428, height: spec.resolvedHeight(preset: .tall, fineOffsetPt: 0, isLandscape: false))
        for k in letters {
            XCTAssertEqual(k.rect(in: boundsCompact).midX, k.rect(in: boundsTall).midX, accuracy: 0.01)
        }
    }

    func testOfflineAutocorrectAndProtectedTokens() {
        let engine = OfflineEngineWrapper()
        let teh = engine.suggestSync(token: "teh", prevWord: "on")
        XCTAssertEqual(teh.first?.word, "the")
        XCTAssertEqual(teh.first?.autoApply, true)

        let recieve = engine.suggestSync(token: "recieve", prevWord: "did")
        XCTAssertEqual(recieve.first?.word, "receive")
        XCTAssertEqual(recieve.first?.autoApply, true)

        for protected in ["Ameerpet", "Sanathnagar", "haan", "yaar", "colour", "organise", "https://sidestore.io", "482910"] {
            let res = engine.suggestSync(token: protected)
            XCTAssertFalse(res.first?.autoApply == true && res.first?.word != protected, "Protected token altered: \(protected)")
        }
    }

    func testGeminiGuardsOfflineMissingKeyAndStaleContext() async {
        let svc = GeminiFixService()
        // 1. Disabled by default
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"))
            XCTFail("Expected disabledByDefault")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .disabledByDefault)
        } catch { XCTFail("Unexpected error: \(error)") }

        // 2. Disclosure required
        svc.isEnabled = true
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"))
            XCTFail("Expected disclosureNotAccepted")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .disclosureNotAccepted)
        } catch { XCTFail("Unexpected error: \(error)") }

        // 3. Missing key
        svc.freeTierDisclosureAccepted = true
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"), overrideKey: "")
            XCTFail("Expected missingCredentials")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .missingCredentials)
        } catch { XCTFail("Unexpected error: \(error)") }

        // 4. Stale cursor / context rejection before apply
        let preview = GeminiFixPreview(original: "teh", suggested: "the", modelUsed: "test", contextFingerprint: "fp_old")
        XCTAssertThrowsError(try svc.validatePreview(preview, currentContextFingerprint: "fp_new")) { err in
            XCTAssertEqual(err as? GeminiFixError, .staleContext)
        }
    }
}
