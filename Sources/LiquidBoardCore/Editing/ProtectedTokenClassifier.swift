import Foundation

public enum ProtectedTokenClassifier {
    /// Common Indian English (en-IN) spellings that must never be rewritten to US English.
    public static let indianEnglishProtected: Set<String> = [
        "colour", "colours", "coloured", "colouring",
        "favour", "favours", "favoured", "favourite", "favourites",
        "honour", "honours", "honoured", "honourable",
        "labour", "labours", "laboured",
        "neighbour", "neighbours", "neighbourhood",
        "organise", "organises", "organised", "organising", "organisation",
        "realise", "realises", "realised", "realising",
        "analyse", "analyses", "analysed", "analysing",
        "centre", "centres", "centred", "metre", "metres", "kilometre", "kilometres",
        "theatre", "theatres", "litre", "litres",
        "programme", "programmes", "dialogue", "catalogue",
        "defence", "offence", "licence", "practise",
        "travelling", "travelled", "traveller", "cancelled", "cancelling",
        "jewellery", "cheque", "tyre", "pyjama", "kerb", "grey", "aluminium", "aeroplane"
    ]

    /// Returns true if the token should never be auto-corrected.
    public static func isProtected(_ token: String, knownDictionary: Set<String> = []) -> Bool {
        let trimmed = token.trimmingCharacters(in: .punctuationCharacters)
        if trimmed.isEmpty || trimmed.count <= 1 { return true }

        // 1. URLs, domains, file paths, emails
        let lower = trimmed.lowercased()
        if lower.contains("://") || lower.hasPrefix("www.") || lower.contains("@") || lower.contains("/") || lower.contains("\\") {
            return true
        }
        if lower.contains(".") && !lower.hasSuffix(".") {
            return true
        }

        // 2. Numbers, OTPs, currency, alphanumeric codes (e.g., 482910, ₹500, A1B2C3)
        if trimmed.unicodeScalars.contains(where: { CharacterSet.decimalDigits.contains($0) }) {
            return true
        }

        // 3. Code identifiers: camelCase, PascalCase, snake_case, ALL_CAPS acronyms
        if trimmed.contains("_") || trimmed.contains("$") || trimmed.contains("#") {
            return true
        }
        let chars = Array(trimmed)
        let upperCount = chars.filter { $0.isUppercase }.count
        if upperCount == chars.count && chars.count >= 2 {
            // ALL CAPS acronym (OTP, UPI, API, etc.)
            return true
        }
        if upperCount >= 2 && chars.contains(where: { $0.isLowercase }) {
            // camelCase or PascalCase code identifier
            return true
        }

        // 4. Capitalized proper nouns (e.g., Ameerpet, Sanathnagar, Rahul)
        if let first = chars.first, first.isUppercase {
            return true
        }

        // 5. Indian English spellings
        if indianEnglishProtected.contains(lower) {
            return true
        }

        // 6. Repeated expressive letters (3+ identical consecutive letters like "loooool", "yaaaar", "haaaan")
        var run = 1
        var prev: Character?
        for ch in lower {
            if ch == prev {
                run += 1
                if run >= 3 { return true }
            } else {
                run = 1
            }
            prev = ch
        }

        // 7. Already a known dictionary word (English, Hinglish, Indian city/slang)
        if knownDictionary.contains(lower) {
            return true
        }

        return false
    }
}
