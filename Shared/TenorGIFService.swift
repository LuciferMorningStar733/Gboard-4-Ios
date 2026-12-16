import Foundation
import Security
import UIKit

public struct TenorGIFResult: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let previewURL: URL
    public let gifURL: URL
}

public enum TenorGIFError: Error, Equatable {
    case fullAccessRequired
    case missingAPIKey
    case invalidResponse
    case networkError(String)
}

/// Optional Tenor API v2 GIF search service.
/// Off by default, zero hardcoded keys, requires Allow Full Access ON + user runtime key in Keychain.
public final class TenorGIFService {
    private let keychainService = "com.local.glassboard.tenor"
    private let keychainAccount = "tenor_api_key"
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func saveAPIKey(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return false }
        deleteAPIKey()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    public func loadAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty else {
            return nil
        }
        return key
    }

    public func deleteAPIKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    public func search(query: String, hasFullAccess: Bool) async throws -> [TenorGIFResult] {
        guard hasFullAccess else { throw TenorGIFError.fullAccessRequired }
        guard let key = loadAPIKey() else { throw TenorGIFError.missingAPIKey }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let encodedQ = (q.isEmpty ? "trending" : q).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "trending"
        let encodedKey = key.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let endpoint = q.isEmpty
            ? "https://tenor.googleapis.com/v2/featured?key=\(encodedKey)&limit=12&media_filter=tinygif,gif"
            : "https://tenor.googleapis.com/v2/search?q=\(encodedQ)&key=\(encodedKey)&limit=12&media_filter=tinygif,gif"

        guard let url = URL(string: endpoint) else { throw TenorGIFError.invalidResponse }
        var req = URLRequest(url: url, timeoutInterval: 8.0)
        req.httpMethod = "GET"

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw TenorGIFError.invalidResponse
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json["results"] as? [[String: Any]] else {
            throw TenorGIFError.invalidResponse
        }

        return results.compactMap { item in
            guard let id = item["id"] as? String,
                  let media = item["media_formats"] as? [String: Any] else { return nil }
            let tiny = (media["tinygif"] as? [String: Any])?["url"] as? String
            let full = (media["gif"] as? [String: Any])?["url"] as? String
            guard let previewStr = tiny ?? full, let previewURL = URL(string: previewStr),
                  let gifStr = full ?? tiny, let gifURL = URL(string: gifStr) else {
                return nil
            }
            let title = (item["content_description"] as? String) ?? "GIF"
            return TenorGIFResult(id: id, title: title, previewURL: previewURL, gifURL: gifURL)
        }
    }

    public func downloadAndCopyGIF(from url: URL, hasFullAccess: Bool) async throws {
        guard hasFullAccess else { throw TenorGIFError.fullAccessRequired }
        var req = URLRequest(url: url, timeoutInterval: 10.0)
        req.httpMethod = "GET"
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), !data.isEmpty else {
            throw TenorGIFError.invalidResponse
        }
        await MainActor.run {
            UIPasteboard.general.setData(data, forPasteboardType: "com.compuserve.gif")
        }
    }
}
