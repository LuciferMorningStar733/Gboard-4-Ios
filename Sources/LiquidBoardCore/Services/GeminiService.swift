import Foundation
import Security

public enum GeminiError: Error, Equatable, Sendable {
    case disabledByDefault
    case disclosureNotAccepted
    case missingCredentials
    case invalidEndpoint
    case rateLimitedOrQuotaExceeded
    case networkUnavailable
    case timeout
    case cancelled
    case staleContext
    case invalidResponse(String)
}

public struct GeminiConfig: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var hasAcceptedDisclosure: Bool
    public var relayEndpointURL: String?
    public var selectedModel: String

    public init(
        isEnabled: Bool = false,
        hasAcceptedDisclosure: Bool = false,
        relayEndpointURL: String? = nil,
        selectedModel: String = ""
    ) {
        self.isEnabled = isEnabled
        self.hasAcceptedDisclosure = hasAcceptedDisclosure
        self.relayEndpointURL = relayEndpointURL
        self.selectedModel = selectedModel
    }
}

public struct GeminiFixRequest: Equatable, Sendable {
    public let snippet: String
    public let contextSnapshotBefore: String
    public let revision: UInt64

    public init(snippet: String, contextSnapshotBefore: String, revision: UInt64) {
        self.snippet = snippet
        self.contextSnapshotBefore = contextSnapshotBefore
        self.revision = revision
    }
}

public protocol KeychainStoring {
    func saveAPIKey(_ key: String) -> Bool
    func loadAPIKey() -> String?
    func deleteAPIKey() -> Bool
}

public final class KeychainStore: KeychainStoring {
    private let service = "com.liquidboard.gemini.byok"
    private let account = "user_api_key"

    public init() {}

    public func saveAPIKey(_ key: String) -> Bool {
        let data = Data(key.utf8)
        _ = deleteAPIKey()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: data
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    public func loadAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public func deleteAPIKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

/// Optional manual AI Fix service.
/// Off by default, never sends clipboard/OTPs/background typing, verifies model availability,
/// enforces short timeout, 429 handling, no retry storm, and stale-context rejection.
public final class GeminiService {
    public static let freeTierDisclosureText =
        "Manual AI Fix sends ONLY the snippet you explicitly preview and approve. " +
        "When using a free-tier Google Gemini API key, Google may log or use prompts per Gemini API free-tier terms. " +
        "Never send passwords, OTPs, or sensitive data. Direct BYOK stores your key in this device's Keychain; " +
        "for stronger isolation, use a self-hosted HTTPS relay."

    private let session: URLSession
    private let keychain: KeychainStoring
    private var activeTask: URLSessionDataTask?

    public init(session: URLSession = .shared, keychain: KeychainStoring = KeychainStore()) {
        self.session = session
        self.keychain = keychain
    }

    public func cancelActiveRequest() {
        activeTask?.cancel()
        activeTask = nil
    }

    /// Queries `/v1beta/models` for the configured BYOK key to verify current model availability
    /// instead of hardcoding a retired model.
    public func fetchAvailableModels(apiKey: String, completion: @escaping (Result<[String], GeminiError>) -> Void) {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            completion(.failure(.missingCredentials))
            return
        }
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models?key=\(trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") else {
            completion(.failure(.invalidEndpoint))
            return
        }
        var req = URLRequest(url: url, timeoutInterval: 10)
        req.httpMethod = "GET"

        activeTask?.cancel()
        let task = session.dataTask(with: req) { data, response, error in
            if let err = error as NSError? {
                if err.code == NSURLErrorCancelled { completion(.failure(.cancelled)); return }
                if err.code == NSURLErrorTimedOut { completion(.failure(.timeout)); return }
                completion(.failure(.networkUnavailable))
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(.failure(.invalidResponse("No HTTP response")))
                return
            }
            if http.statusCode == 429 {
                completion(.failure(.rateLimitedOrQuotaExceeded))
                return
            }
            guard (200...299).contains(http.statusCode), let data else {
                completion(.failure(.invalidResponse("HTTP \(http.statusCode)")))
                return
            }
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let models = json["models"] as? [[String: Any]] else {
                completion(.failure(.invalidResponse("Malformed models list")))
                return
            }
            let names: [String] = models.compactMap { m in
                guard let name = m["name"] as? String,
                      let methods = m["supportedGenerationMethods"] as? [String],
                      methods.contains("generateContent") else { return nil }
                return name.replacingOccurrences(of: "models/", with: "")
            }
            completion(.success(names))
        }
        activeTask = task
        task.resume()
    }

    public func requestManualFix(
        request: GeminiFixRequest,
        config: GeminiConfig,
        currentStateProvider: @escaping () -> (beforeCursor: String, revision: UInt64),
        completion: @escaping (Result<String, GeminiError>) -> Void
    ) {
        guard config.isEnabled else {
            completion(.failure(.disabledByDefault))
            return
        }
        guard config.hasAcceptedDisclosure else {
            completion(.failure(.disclosureNotAccepted))
            return
        }

        let relay = config.relayEndpointURL?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let urlRequest: URLRequest

        if !relay.isEmpty {
            guard let url = URL(string: relay), url.scheme == "https" else {
                completion(.failure(.invalidEndpoint))
                return
            }
            var req = URLRequest(url: url, timeoutInterval: 10)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: ["text": request.snippet])
            urlRequest = req
        } else {
            guard let apiKey = keychain.loadAPIKey(), !apiKey.isEmpty else {
                completion(.failure(.missingCredentials))
                return
            }
            let model = config.selectedModel.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !model.isEmpty else {
                completion(.failure(.invalidResponse("No verified model selected. Tap Verify Models first.")))
                return
            }
            guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") else {
                completion(.failure(.invalidEndpoint))
                return
            }
            var req = URLRequest(url: url, timeoutInterval: 10)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let prompt = "Fix spelling and grammar in this snippet. Preserve Indian English, Hinglish, and names. Return ONLY the corrected text:\n\n\(request.snippet)"
            let body: [String: Any] = [
                "contents": [["parts": [["text": prompt]]]],
                "generationConfig": ["temperature": 0.1, "maxOutputTokens": 256]
            ]
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
            urlRequest = req
        }

        activeTask?.cancel()
        let task = session.dataTask(with: urlRequest) { data, response, error in
            if let err = error as NSError? {
                if err.code == NSURLErrorCancelled { completion(.failure(.cancelled)); return }
                if err.code == NSURLErrorTimedOut { completion(.failure(.timeout)); return }
                completion(.failure(.networkUnavailable))
                return
            }
            let state = currentStateProvider()
            guard state.revision == request.revision && state.beforeCursor == request.contextSnapshotBefore else {
                completion(.failure(.staleContext))
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(.failure(.invalidResponse("No HTTP response")))
                return
            }
            if http.statusCode == 429 {
                completion(.failure(.rateLimitedOrQuotaExceeded))
                return
            }
            guard (200...299).contains(http.statusCode), let data else {
                completion(.failure(.invalidResponse("HTTP \(http.statusCode)")))
                return
            }
            guard let text = Self.extractText(from: data) else {
                completion(.failure(.invalidResponse("Empty or unparseable model output")))
                return
            }
            completion(.success(text))
        }
        activeTask = task
        task.resume()
    }

    public static func extractText(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let direct = json["text"] as? String {
            let t = direct.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        if let candidates = json["candidates"] as? [[String: Any]],
           let first = candidates.first,
           let content = first["content"] as? [String: Any],
           let parts = content["parts"] as? [[String: Any]],
           let text = parts.first?["text"] as? String {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        return nil
    }
}
