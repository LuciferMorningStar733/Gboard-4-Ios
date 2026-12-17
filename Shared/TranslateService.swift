import Foundation

public enum TranslateTargetLanguage: String, CaseIterable, Identifiable {
    case hindi = "Hindi"
    case hinglish = "Hinglish (Roman Hindi)"
    case telugu = "Telugu"
    case english = "English"
    case tamil = "Tamil"
    case urdu = "Urdu"

    public var id: String { rawValue }
    public var isoCode: String {
        switch self {
        case .hindi: return "hi"
        case .hinglish: return "hi-Latn"
        case .telugu: return "te"
        case .english: return "en"
        case .tamil: return "ta"
        case .urdu: return "ur"
        }
    }
}

final class TranslateService {
    let gemini: GeminiFixService
    init(gemini:GeminiFixService = GeminiFixService()) { self.gemini = gemini }
    func translate(text:String, target:TranslateTargetLanguage,hasFullAccess:Bool) async throws -> String {
        guard hasFullAccess else { throw GeminiFixError.noNetwork }
        return try await gemini.requestFix(.init(snippet:text,contextFingerprint:text),target:target).suggested
    }
}
