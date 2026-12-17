import Foundation
struct RelayConfig: Codable {
    let url:URL
    let token:String
    static func decode(_ s:String) -> Self? {
        guard s.hasPrefix("GBRelay:"), s.count < 2000,
              let data = Data(base64Encoded:String(s.dropFirst(8))),
              let config = try? JSONDecoder().decode(Self.self,from:data),
              config.url.scheme == "https", config.url.host != nil,config.url.user == nil,
              config.url.query == nil,config.token.count >= 24 else { return nil }
        return config
    }
}
func serviceMessage(_ error:Error) -> String {
    switch error as? GeminiFixError {
    case .noNetwork: return "Offline. Typing still works."
    case .timeout: return "Request timed out."
    case .quotaExceeded429: return "Quota reached. Try later."
    case .missingCredentials: return "Configure a key or private relay."
    default: return "No result. Check the service or credentials."
    }
}
