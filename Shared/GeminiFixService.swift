import Foundation
import Security

public enum GeminiFixError: Error, Equatable {
    case disabledByDefault
    case disclosureNotAccepted
    case fullAccessRequired
    case missingCredentials
    case noNetwork
    case quotaExceeded429
    case timeout
    case staleContext
    case invalidResponse
    case httpStatus(Int)
}

public enum TranslationLanguage: String, CaseIterable, Identifiable {
    case english = "English"
    case hindi = "Hindi"
    case hinglish = "Hinglish (Roman Hindi)"
    case telugu = "Telugu"
    case tamil = "Tamil"
    case urdu = "Urdu"

    public var id: String { rawValue }
}

public struct GeminiFixRequest: Equatable {
    public let snippet: String
    public let contextFingerprint: String
}

public struct GeminiFixPreview: Equatable {
    public let original: String
    public let suggested: String
    public let modelUsed: String
    public let contextFingerprint: String
}

/// Optional, manual-only Gemini AI Fix service.
/// OFF by default. Never called on background keystrokes.
/// Verifies live available models via /v1beta/models rather than hardcoding retired model IDs.
public final class GeminiFixService {
    private static let keychainService = "com.local.glassboard.gemini"
    private static let keychainAccount = "byok_api_key"

    public var isEnabled: Bool = false
    public var freeTierDisclosureAccepted: Bool = false
    public var relayEndpointURL: URL?
    public var preferredModel: String?

    private let session: URLSession
    private var activeTask: Task<GeminiFixPreview, Error>?

    public init(session: URLSession? = nil) {
        if let s = session {
            self.session = s
        } else {
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = 8.0
            cfg.timeoutIntervalForResource = 10.0
            cfg.waitsForConnectivity = false
            self.session = URLSession(configuration: cfg)
        }
    }

    public func cancelInFlight() {
        activeTask?.cancel()
        activeTask = nil
    }

    // MARK: - Keychain BYOK (Explicit Opt-In)
    @discardableResult
    public func saveAPIKeyToKeychain(_ apiKey: String) -> Bool {
        let data = Data(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
        guard !data.isEmpty else { return true }
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }

    public func loadAPIKeyFromKeychain() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8),
              !key.isEmpty else { return nil }
        return key
    }

    public func deleteAPIKeyFromKeychain() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    /// Queries the live Gemini /v1beta/models endpoint for the configured key
    /// and selects the fastest available Flash-Lite / Flash text model supporting generateContent.
    public func discoverAvailableModels(apiKey: String) async throws -> [String] {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models?key=\(apiKey)") else {
            throw GeminiFixError.invalidResponse
        }
        let (data, resp) = try await performRequest(URLRequest(url: url))
        guard let http = resp as? HTTPURLResponse else { throw GeminiFixError.invalidResponse }
        if http.statusCode == 429 { throw GeminiFixError.quotaExceeded429 }
        guard (200...299).contains(http.statusCode) else { throw GeminiFixError.httpStatus(http.statusCode) }

        struct ModelsResp: Decodable {
            struct ModelInfo: Decodable {
                let name: String
                let supportedGenerationMethods: [String]?
            }
            let models: [ModelInfo]?
        }
        let decoded = try JSONDecoder().decode(ModelsResp.self, from: data)
        let valid = (decoded.models ?? [])
            .filter { ($0.supportedGenerationMethods ?? []).contains("generateContent") }
            .map { $0.name.replacingOccurrences(of: "models/", with: "") }
            .filter { $0.contains("flash") && !$0.contains("tts") && !$0.contains("image") && !$0.contains("live") }
        return valid
    }

    /// Manual AI Fix: strictly bounded to the user-selected snippet; returns a preview that MUST be
    /// verified against current cursor fingerprint before applying.
    public func requestFix(_ req: GeminiFixRequest, overrideKey: String? = nil) async throws -> GeminiFixPreview {
        guard isEnabled else { throw GeminiFixError.disabledByDefault }
        guard freeTierDisclosureAccepted else { throw GeminiFixError.disclosureNotAccepted }

        let snippet = String(req.snippet.trimmingCharacters(in: .whitespacesAndNewlines).prefix(280))
        guard !snippet.isEmpty else { throw GeminiFixError.invalidResponse }

        let task = Task<GeminiFixPreview, Error> {
            if let relay = relayEndpointURL {
                var r = URLRequest(url: relay)
                r.httpMethod = "POST"
                r.setValue("application/json", forHTTPHeaderField: "Content-Type")
                r.httpBody = try JSONSerialization.data(withJSONObject: ["snippet": snippet])
                let (data, resp) = try await performRequest(r)
                guard let http = resp as? HTTPURLResponse else { throw GeminiFixError.invalidResponse }
                if http.statusCode == 429 { throw GeminiFixError.quotaExceeded429 }
                guard (200...299).contains(http.statusCode) else { throw GeminiFixError.httpStatus(http.statusCode) }
                let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                guard let fixed = obj?["text"] as? String else { throw GeminiFixError.invalidResponse }
                return GeminiFixPreview(original: snippet, suggested: fixed.trimmingCharacters(in: .whitespacesAndNewlines), modelUsed: (obj?["model"] as? String) ?? "relay", contextFingerprint: req.contextFingerprint)
            }

            guard let apiKey = overrideKey ?? loadAPIKeyFromKeychain(), !apiKey.isEmpty else {
                throw GeminiFixError.missingCredentials
            }
            let model: String
            if let pref = preferredModel, !pref.isEmpty {
                model = pref
            } else {
                let models = try await discoverAvailableModels(apiKey: apiKey)
                guard let picked = models.first(where: { $0.contains("flash-lite") }) ?? models.first else {
                    throw GeminiFixError.invalidResponse
                }
                model = picked
            }

            guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)") else {
                throw GeminiFixError.invalidResponse
            }
            let payload: [String: Any] = [
                "contents": [[
                    "parts": [[
                        "text": "Fix spelling and grammar only. Preserve Indian English (colour, organise), Hinglish (haan, yaar), names, and meaning. Return ONLY the corrected text:\n\(snippet)"
                    ]]
                ]],
                "generationConfig": ["temperature": 0.1, "maxOutputTokens": 128]
            ]
            var r = URLRequest(url: url)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try JSONSerialization.data(withJSONObject: payload)

            let (data, resp) = try await performRequest(r)
            guard let http = resp as? HTTPURLResponse else { throw GeminiFixError.invalidResponse }
            if http.statusCode == 429 { throw GeminiFixError.quotaExceeded429 }
            guard (200...299).contains(http.statusCode) else { throw GeminiFixError.httpStatus(http.statusCode) }

            let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let cands = root?["candidates"] as? [[String: Any]]
            let content = cands?.first?["content"] as? [String: Any]
            let parts = content?["parts"] as? [[String: Any]]
            guard let text = parts?.first?["text"] as? String else { throw GeminiFixError.invalidResponse }

            return GeminiFixPreview(
                original: snippet,
                suggested: text.trimmingCharacters(in: .whitespacesAndNewlines),
                modelUsed: model,
                contextFingerprint: req.contextFingerprint
            )
        }

        activeTask?.cancel()
        activeTask = task
        return try await task.value
    }

    public func validatePreview(_ preview: GeminiFixPreview, currentContextFingerprint: String) throws -> String {
        guard preview.contextFingerprint == currentContextFingerprint else {
            throw GeminiFixError.staleContext
        }
        return preview.suggested
    }

    /// Explicit, manual-only inline translation between English, Hindi, Hinglish, Telugu, Tamil, and Urdu.
    /// Gated behind Allow Full Access ON + visible free-tier disclosure + runtime BYOK or self-hosted HTTPS relay.
    public func requestTranslation(
        _ req: GeminiFixRequest,
        from source: TranslationLanguage,
        to target: TranslationLanguage,
        hasFullAccess: Bool,
        overrideKey: String? = nil
    ) async throws -> GeminiFixPreview {
        guard hasFullAccess else { throw GeminiFixError.fullAccessRequired }
        guard freeTierDisclosureAccepted else { throw GeminiFixError.disclosureNotAccepted }
        let snippet = String(req.snippet.trimmingCharacters(in: .whitespacesAndNewlines).prefix(320))
        guard !snippet.isEmpty else { throw GeminiFixError.invalidResponse }

        if let relay = relayEndpointURL {
            var r = URLRequest(url: relay)
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try JSONSerialization.data(withJSONObject: [
                "snippet": snippet,
                "mode": "translate",
                "from": source.rawValue,
                "to": target.rawValue
            ])
            let (data, resp) = try await performRequest(r)
            guard let http = resp as? HTTPURLResponse else { throw GeminiFixError.invalidResponse }
            if http.statusCode == 429 { throw GeminiFixError.quotaExceeded429 }
            guard (200...299).contains(http.statusCode) else { throw GeminiFixError.httpStatus(http.statusCode) }
            let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let translated = obj?["text"] as? String else { throw GeminiFixError.invalidResponse }
            return GeminiFixPreview(
                original: snippet,
                suggested: translated.trimmingCharacters(in: .whitespacesAndNewlines),
                modelUsed: (obj?["model"] as? String) ?? "relay",
                contextFingerprint: req.contextFingerprint
            )
        }

        guard let apiKey = overrideKey ?? loadAPIKeyFromKeychain(), !apiKey.isEmpty else {
            throw GeminiFixError.missingCredentials
        }
        let model: String
        if let pref = preferredModel, !pref.isEmpty {
            model = pref
        } else {
            let models = try await discoverAvailableModels(apiKey: apiKey)
            guard let picked = models.first(where: { $0.contains("flash-lite") }) ?? models.first else {
                throw GeminiFixError.invalidResponse
            }
            model = picked
        }

        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)") else {
            throw GeminiFixError.invalidResponse
        }
        let prompt = "Translate from \(source.rawValue) to \(target.rawValue). Keep natural tone and names intact. Return ONLY the translated text:\n\(snippet)"
        let payload: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": ["temperature": 0.2, "maxOutputTokens": 192]
        ]
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, resp) = try await performRequest(r)
        guard let http = resp as? HTTPURLResponse else { throw GeminiFixError.invalidResponse }
        if http.statusCode == 429 { throw GeminiFixError.quotaExceeded429 }
        guard (200...299).contains(http.statusCode) else { throw GeminiFixError.httpStatus(http.statusCode) }

        let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let cands = root?["candidates"] as? [[String: Any]]
        let content = cands?.first?["content"] as? [String: Any]
        let parts = content?["parts"] as? [[String: Any]]
        guard let text = parts?.first?["text"] as? String else { throw GeminiFixError.invalidResponse }

        return GeminiFixPreview(
            original: snippet,
            suggested: text.trimmingCharacters(in: .whitespacesAndNewlines),
            modelUsed: model,
            contextFingerprint: req.contextFingerprint
        )
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch let err as URLError {
            if err.code == .notConnectedToInternet || err.code == .networkConnectionLost {
                throw GeminiFixError.noNetwork
            }
            if err.code == .timedOut {
                throw GeminiFixError.timeout
            }
            throw err
        }
    }
}
