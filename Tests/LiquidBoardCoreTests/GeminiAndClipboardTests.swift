import XCTest
@testable import LiquidBoardCore

private final class MockKeychain: KeychainStoring {
    var stored: String?
    func saveAPIKey(_ key: String) -> Bool { stored = key; return true }
    func loadAPIKey() -> String? { stored }
    func deleteAPIKey() -> Bool { stored = nil; return true }
}

private final class MockURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        do {
            let (resp, data) = try handler(request)
            client?.urlProtocol(self, didReceive: resp, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}
}

final class GeminiAndClipboardTests: XCTestCase {
    private func makeMockSession() -> URLSession {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: cfg)
    }

    func testGeminiDisabledByDefaultAndMissingKey() {
        let keychain = MockKeychain()
        let service = GeminiService(session: makeMockSession(), keychain: keychain)
        let req = GeminiFixRequest(snippet: "teh cat", contextSnapshotBefore: "teh cat", revision: 1)

        let exp1 = expectation(description: "disabled")
        service.requestManualFix(request: req, config: GeminiConfig(), currentStateProvider: { ("teh cat", 1) }) { res in
            if case .failure(.disabledByDefault) = res { exp1.fulfill() }
        }

        let exp2 = expectation(description: "missingKey")
        let enabledCfg = GeminiConfig(isEnabled: true, hasAcceptedDisclosure: true, selectedModel: "gemini-2.5-flash")
        service.requestManualFix(request: req, config: enabledCfg, currentStateProvider: { ("teh cat", 1) }) { res in
            if case .failure(.missingCredentials) = res { exp2.fulfill() }
        }

        wait(for: [exp1, exp2], timeout: 2.0)
    }

    func testGeminiQuota429AndStaleResponseRejected() {
        let keychain = MockKeychain()
        _ = keychain.saveAPIKey("dummy-test-key")
        let service = GeminiService(session: makeMockSession(), keychain: keychain)
        let cfg = GeminiConfig(isEnabled: true, hasAcceptedDisclosure: true, selectedModel: "gemini-2.5-flash")
        let req = GeminiFixRequest(snippet: "teh cat", contextSnapshotBefore: "teh cat", revision: 1)

        // 429 test
        MockURLProtocol.handler = { urlReq in
            let resp = HTTPURLResponse(url: urlReq.url!, statusCode: 429, httpVersion: nil, headerFields: nil)!
            return (resp, Data())
        }
        let exp429 = expectation(description: "429")
        service.requestManualFix(request: req, config: cfg, currentStateProvider: { ("teh cat", 1) }) { res in
            if case .failure(.rateLimitedOrQuotaExceeded) = res { exp429.fulfill() }
        }
        wait(for: [exp429], timeout: 2.0)

        // Stale context test (revision changed to 2 while request was in flight)
        MockURLProtocol.handler = { urlReq in
            let resp = HTTPURLResponse(url: urlReq.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let data = #"{"candidates":[{"content":{"parts":[{"text":"the cat"}]}}]}"#.data(using: .utf8)!
            return (resp, data)
        }
        let expStale = expectation(description: "stale")
        service.requestManualFix(request: req, config: cfg, currentStateProvider: { ("teh cat moved", 2) }) { res in
            if case .failure(.staleContext) = res { expStale.fulfill() }
        }
        wait(for: [expStale], timeout: 2.0)
    }

    func testClipboardStoreAddPinClear() {
        let defaults = UserDefaults(suiteName: "ClipTest.\(UUID().uuidString)")!
        let store = ClipboardStore(defaults: defaults, maxUnpinnedCount: 5, retentionDays: 7)
        store.addSnippet("Ameerpet Metro", pinned: true)
        store.addSnippet("Order #1234")
        XCTAssertEqual(store.snippets.count, 2)
        XCTAssertTrue(store.snippets.first(where: { $0.text == "Ameerpet Metro" })?.isPinned == true)
        store.clearAll()
        XCTAssertTrue(store.snippets.isEmpty)
    }
}
