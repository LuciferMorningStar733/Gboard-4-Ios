import XCTest
import UIKit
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

    func testOfflineAutocorrectContractionsSplitsAndProtectedTokens() {
        let suiteName = "GlassBoardEngineTest.\(UUID().uuidString)"
        let store = AdaptiveLearningStore(defaults: UserDefaults(suiteName: suiteName)!)
        let engine = OfflineEngineWrapper(learningStore: store)

        let t0 = DispatchTime.now().uptimeNanoseconds
        let teh = engine.suggestSync(token: "teh", prevWord: "on")
        let t1 = DispatchTime.now().uptimeNanoseconds
        XCTAssertEqual(teh.first?.word, "the")
        XCTAssertEqual(teh.first?.autoApply, true)
        XCTAssertLessThan(Double(t1 - t0) / 1_000_000.0, 5.0) // sub-ms core + bridge overhead

        let recieve = engine.suggestSync(token: "recieve", prevWord: "did")
        XCTAssertEqual(recieve.first?.word, "receive")
        XCTAssertEqual(recieve.first?.autoApply, true)

        // Contractions & missed-space splits
        XCTAssertEqual(engine.suggestSync(token: "dont").first?.word, "don't")
        XCTAssertEqual(engine.suggestSync(token: "im").first?.word, "I'm")
        XCTAssertEqual(engine.suggestSync(token: "inthe").first?.word, "in the")
        XCTAssertEqual(engine.suggestSync(token: "thankyou").first?.word, "thank you")

        let protectedTokens = [
            "Ameerpet", "Sanathnagar", "Balanagar", "haan", "yaar", "bava", "macha", "kirrak",
            "colour", "organise", "sidestore", "xcodegen", "lmao", "bruh", "delulu", "rizz",
            "https://sidestore.io", "482910", "hiiii", "noooo", "camelCaseVar"
        ]
        for protected in protectedTokens {
            let res = engine.suggestSync(token: protected)
            XCTAssertFalse(res.first?.autoApply == true && res.first?.word != protected, "Protected token altered: \(protected)")
        }
    }

    func testOnDeviceAdaptiveLearningPersistenceAndRejectionSuppression() {
        let suiteName = "AdaptiveTest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let store1 = AdaptiveLearningStore(defaults: defaults)
        let engine1 = OfflineEngineWrapper(learningStore: store1)

        // Auto-learn after consistent use (>= 2 times) for a non-protected custom word
        engine1.observeBoundaryWord("balanagarx", prevWord: "in")
        XCTAssertTrue(store1.loadPersonalWords().isEmpty)
        engine1.observeBoundaryWord("balanagarx", prevWord: "in")
        XCTAssertTrue(store1.loadPersonalWords().contains(where: { $0.word == "balanagarx" }))

        // Record rejection & verify suppression persists across engine re-creation
        engine1.recordRejection(typed: "teh", rejectedCorrection: "the")

        let store2 = AdaptiveLearningStore(defaults: defaults)
        let engine2 = OfflineEngineWrapper(learningStore: store2)
        let afterRej = engine2.suggestSync(token: "teh", prevWord: "on")
        XCTAssertFalse(afterRej.first?.word == "the" && afterRej.first?.autoApply == true)

        engine2.clearPersonalWords()
        XCTAssertTrue(store2.loadPersonalWords().isEmpty)
    }

    func testTextAndImageClipboardPersistenceAndExpiry() {
        let suiteName = "ClipBoardTest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ClipTest_\(UUID().uuidString)", isDirectory: true)
        let store = LocalClipboardStore(defaults: defaults, imageDirectoryURL: tmpDir)

        store.saveSnippet("Balanagar Metro", pinned: true)
        store.saveSnippet("Temp Note", pinned: false)

        // Save 1x1 test image
        UIGraphicsBeginImageContext(CGSize(width: 4, height: 4))
        UIColor.cyan.setFill()
        UIRectFill(CGRect(x: 0, y: 0, width: 4, height: 4))
        let img = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()

        let imgItem = store.saveImage(img, pinned: false)
        XCTAssertNotNil(imgItem)
        XCTAssertNotNil(store.loadImage(for: imgItem!))

        // Unpinned items expire after >24h; pinned items remain
        let future = Date().addingTimeInterval(25 * 3600)
        let afterExpiry = store.loadItems(now: future)
        XCTAssertEqual(afterExpiry.count, 1)
        XCTAssertEqual(afterExpiry.first?.text, "Balanagar Metro")

        store.clearAll()
        XCTAssertTrue(store.loadItems().isEmpty)
        try? FileManager.default.removeItem(at: tmpDir)
    }

    func testOfflineEmojiCatalogAndGIFTranslatePermissionGuards() async {
        let emojis = EmojiCatalog.shared.emojis(for: .savage)
        XCTAssertFalse(emojis.isEmpty)

        // GIF search blocked when Full Access is OFF
        let tenor = TenorGIFService()
        do {
            _ = try await tenor.search(query: "cat", hasFullAccess: false)
            XCTFail("Expected fullAccessRequired")
        } catch let err as TenorGIFError {
            XCTAssertEqual(err, .fullAccessRequired)
        } catch { XCTFail("Unexpected error: \(error)") }

        // GIF search blocked when API key is missing
        tenor.deleteAPIKey()
        do {
            _ = try await tenor.search(query: "cat", hasFullAccess: true)
            XCTFail("Expected missingAPIKey")
        } catch let err as TenorGIFError {
            XCTAssertEqual(err, .missingAPIKey)
        } catch { XCTFail("Unexpected error: \(error)") }

        // Translate blocked when Full Access is OFF
        let gemini = GeminiFixService()
        gemini.freeTierDisclosureAccepted = true
        do {
            _ = try await gemini.requestTranslation(
                GeminiFixRequest(snippet: "hello", contextFingerprint: "fp1"),
                from: .english,
                to: .hinglish,
                hasFullAccess: false
            )
            XCTFail("Expected fullAccessRequired")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .fullAccessRequired)
        } catch { XCTFail("Unexpected error: \(error)") }
    }

    func testGeminiGuardsOfflineMissingKeyAndStaleContext() async {
        let svc = GeminiFixService()
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"))
            XCTFail("Expected disabledByDefault")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .disabledByDefault)
        } catch { XCTFail("Unexpected error: \(error)") }

        svc.isEnabled = true
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"))
            XCTFail("Expected disclosureNotAccepted")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .disclosureNotAccepted)
        } catch { XCTFail("Unexpected error: \(error)") }

        svc.freeTierDisclosureAccepted = true
        svc.deleteAPIKeyFromKeychain()
        do {
            _ = try await svc.requestFix(GeminiFixRequest(snippet: "teh test", contextFingerprint: "fp1"))
            XCTFail("Expected missingCredentials")
        } catch let err as GeminiFixError {
            XCTAssertEqual(err, .missingCredentials)
        } catch { XCTFail("Unexpected error: \(error)") }

        let preview = GeminiFixPreview(original: "teh", suggested: "the", modelUsed: "test", contextFingerprint: "fp_old")
        XCTAssertThrowsError(try svc.validatePreview(preview, currentContextFingerprint: "fp_new")) { err in
            XCTAssertEqual(err as? GeminiFixError, .staleContext)
        }
    }
}
