import Foundation

public struct DictionaryEntry: Codable, Equatable, Sendable {
    public let word: String
    public var frequency: Double
    public var isPinned: Bool
    public var isCustom: Bool

    public init(word: String, frequency: Double, isPinned: Bool = false, isCustom: Bool = false) {
        self.word = word
        self.frequency = frequency
        self.isPinned = isPinned
        self.isCustom = isCustom
    }
}

public final class DictionaryStore {
    public private(set) var baseFrequencies: [String: Double] = [:]
    public private(set) var knownLowercasedWords: Set<String> = []
    public private(set) var properCaseMap: [String: String] = [:]
    public private(set) var bigrams: [String: [String: Double]] = [:]

    public private(set) var personalWords: [String: DictionaryEntry] = [:]
    public private(set) var rejectedCorrections: [String: Set<String>] = [:]
    public private(set) var acceptedCorrections: [String: String] = [:]

    private let defaults: UserDefaults
    private let personalKey = "liquidboard.personalDictionary.v1"
    private let rejectedKey = "liquidboard.rejectedCorrections.v1"
    private let acceptedKey = "liquidboard.acceptedCorrections.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadBaseLexicon()
        loadPersonalState()
    }

    public func isKnownWord(_ word: String) -> Bool {
        let lower = word.lowercased()
        return knownLowercasedWords.contains(lower) || personalWords[lower] != nil
    }

    public func frequency(of word: String) -> Double {
        let lower = word.lowercased()
        if let personal = personalWords[lower] {
            return personal.frequency + (personal.isPinned ? 5000 : 0)
        }
        return baseFrequencies[lower] ?? 0
    }

    public func bigramBoost(previousWord: String?, candidate: String) -> Double {
        guard let prev = previousWord?.lowercased() else { return 0 }
        return bigrams[prev]?[candidate.lowercased()] ?? 0
    }

    public func allCandidateWords() -> [String] {
        var combined = Array(knownLowercasedWords)
        for key in personalWords.keys where !knownLowercasedWords.contains(key) {
            combined.append(key)
        }
        return combined
    }

    public func preferredCasing(for lowercased: String) -> String {
        if let proper = properCaseMap[lowercased] {
            return proper
        }
        if let personal = personalWords[lowercased] {
            return personal.word
        }
        return lowercased
    }

    // MARK: - Personal Dictionary Management

    public func addOrPinWord(_ word: String, pin: Bool = true) {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let lower = trimmed.lowercased()
        var entry = personalWords[lower] ?? DictionaryEntry(word: trimmed, frequency: 600, isPinned: pin, isCustom: true)
        entry.isPinned = pin
        entry.frequency = max(entry.frequency, 600)
        personalWords[lower] = entry
        savePersonalState()
    }

    public func removeCustomWord(_ word: String) {
        personalWords.removeValue(forKey: word.lowercased())
        savePersonalState()
    }

    public func clearPersonalDictionary() {
        personalWords.removeAll()
        rejectedCorrections.removeAll()
        acceptedCorrections.removeAll()
        savePersonalState()
    }

    public func recordAcceptedCorrection(typed: String, accepted: String, learningEnabled: Bool) {
        guard learningEnabled else { return }
        let t = typed.lowercased()
        let a = accepted.lowercased()
        acceptedCorrections[t] = a
        if var entry = personalWords[a] {
            entry.frequency += 40
            personalWords[a] = entry
        } else {
            personalWords[a] = DictionaryEntry(word: accepted, frequency: (baseFrequencies[a] ?? 200) + 40, isPinned: false, isCustom: false)
        }
        savePersonalState()
    }

    public func recordRejectedCorrection(typed: String, rejected: String, learningEnabled: Bool) {
        guard learningEnabled else { return }
        let t = typed.lowercased()
        var set = rejectedCorrections[t] ?? []
        set.insert(rejected.lowercased())
        rejectedCorrections[t] = set
        // Also learn the typed form locally so it stops getting auto-corrected
        if personalWords[t] == nil {
            personalWords[t] = DictionaryEntry(word: typed, frequency: 350, isPinned: false, isCustom: true)
        }
        savePersonalState()
    }

    public func isRejected(typed: String, candidate: String) -> Bool {
        rejectedCorrections[typed.lowercased()]?.contains(candidate.lowercased()) ?? false
    }

    private func savePersonalState() {
        if let data = try? JSONEncoder().encode(personalWords) {
            defaults.set(data, forKey: personalKey)
        }
        let rejEnc = rejectedCorrections.mapValues { Array($0) }
        if let data = try? JSONEncoder().encode(rejEnc) {
            defaults.set(data, forKey: rejectedKey)
        }
        if let data = try? JSONEncoder().encode(acceptedCorrections) {
            defaults.set(data, forKey: acceptedKey)
        }
    }

    private func loadPersonalState() {
        if let data = defaults.data(forKey: personalKey),
           let decoded = try? JSONDecoder().decode([String: DictionaryEntry].self, from: data) {
            personalWords = decoded
        }
        if let data = defaults.data(forKey: rejectedKey),
           let decoded = try? JSONDecoder().decode([String: [String]].self, from: data) {
            rejectedCorrections = decoded.mapValues { Set($0) }
        }
        if let data = defaults.data(forKey: acceptedKey),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            acceptedCorrections = decoded
        }
    }

    private func loadBaseLexicon() {
        // Core English + en-IN + Hinglish + Indian cities/names + abbreviations.
        // Frequencies represent relative log-scaled corpus weights (higher = more common).
        let weightedWords: [(String, Double)] = [
            // Top function words
            ("the", 10000), ("be", 8500), ("to", 9500), ("of", 9200), ("and", 9400),
            ("a", 9000), ("in", 8800), ("that", 8200), ("have", 8000), ("i", 8900),
            ("it", 8100), ("for", 8300), ("not", 7900), ("on", 8000), ("with", 7800),
            ("he", 7500), ("as", 7400), ("you", 8400), ("do", 7600), ("at", 7500),
            ("this", 7700), ("but", 7300), ("his", 7000), ("by", 7100), ("from", 7200),
            ("they", 7100), ("we", 7200), ("say", 6500), ("her", 6400), ("she", 6600),
            ("or", 6900), ("an", 6800), ("will", 7000), ("my", 7300), ("one", 6800),
            ("all", 6900), ("would", 6700), ("there", 6600), ("their", 6500), ("what", 6900),
            ("so", 6800), ("up", 6400), ("out", 6300), ("if", 6700), ("about", 6500),
            ("who", 6200), ("get", 6600), ("which", 6100), ("go", 6500), ("me", 6800),
            ("when", 6400), ("make", 6200), ("can", 6900), ("like", 6700), ("time", 6400),
            ("no", 6600), ("just", 6500), ("him", 5800), ("know", 6300), ("take", 6000),
            ("people", 5900), ("into", 5900), ("year", 5700), ("your", 6600), ("good", 6400),
            ("some", 6100), ("could", 6000), ("them", 6000), ("see", 6200), ("other", 5800),
            ("than", 5700), ("then", 6000), ("now", 6400), ("look", 5900), ("only", 6000),
            ("come", 6100), ("its", 5700), ("over", 5800), ("think", 6000), ("also", 5900),
            ("back", 6000), ("after", 5800), ("use", 5800), ("two", 5700), ("how", 6300),
            ("our", 5900), ("work", 6100), ("first", 5700), ("well", 6000), ("way", 5800),
            ("even", 5700), ("new", 6000), ("want", 6100), ("because", 5900), ("any", 5700),
            ("these", 5500), ("give", 5700), ("day", 5900), ("most", 5500), ("us", 5600),

            // Common everyday & typo-prone words
            ("receive", 4200), ("separate", 3600), ("definitely", 3800), ("accommodate", 3000),
            ("calendar", 3500), ("necessary", 3700), ("recommend", 3600), ("tomorrow", 4400),
            ("tonight", 4000), ("today", 4600), ("yesterday", 3800), ("morning", 4300),
            ("evening", 4100), ("night", 4400), ("please", 5200), ("thanks", 5100),
            ("thank", 4900), ("sorry", 4800), ("hello", 5000), ("hey", 4900),
            ("meeting", 4200), ("message", 4300), ("phone", 4400), ("number", 4300),
            ("email", 4400), ("address", 4100), ("office", 4200), ("home", 4800),
            ("going", 4900), ("coming", 4600), ("reaching", 3900), ("reached", 3900),
            ("waiting", 4300), ("calling", 4000), ("called", 4000), ("send", 4500),
            ("sent", 4400), ("check", 4600), ("checked", 3800), ("update", 4100),
            ("updated", 3700), ("ready", 4300), ("almost", 4000), ("already", 4200),
            ("always", 4300), ("really", 4700), ("actually", 4300), ("probably", 4000),
            ("maybe", 4400), ("around", 4200), ("before", 4500), ("between", 4000),
            ("friend", 4200), ("friends", 4100), ("family", 4300), ("brother", 3900),
            ("sister", 3800), ("dinner", 4100), ("lunch", 4200), ("breakfast", 3900),
            ("coffee", 4100), ("water", 4300), ("traffic", 4000), ("train", 3800),
            ("flight", 3800), ("station", 3900), ("airport", 3800), ("hotel", 3700),
            ("order", 4200), ("ordered", 3800), ("delivery", 3900), ("payment", 4000),
            ("money", 4200), ("price", 3900), ("share", 4100), ("location", 4100),
            ("minute", 4000), ("minutes", 4200), ("hour", 4000), ("hours", 4100),
            ("second", 4100), ("weekend", 4000), ("software", 3900), ("keyboard", 4100),
            ("battery", 3800), ("screen", 3900), ("network", 3800), ("internet", 3900),
            ("problem", 4200), ("issue", 4100), ("fixed", 3900), ("working", 4300),
            ("great", 4600), ("awesome", 4200), ("nice", 4500), ("super", 4100),
            ("quick", 4000), ("fast", 4200), ("slow", 3800), ("better", 4400),
            ("best", 4500), ("right", 4800), ("wrong", 4200), ("sure", 4700),
            ("fine", 4400), ("okay", 4800), ("done", 4700), ("start", 4200),
            ("stop", 4300), ("help", 4600), ("need", 4800), ("keep", 4200),
            ("let", 4500), ("put", 4200), ("call", 4600), ("text", 4200),
            ("type", 4000), ("typing", 3900), ("swipe", 3800), ("search", 4100),
            ("where", 4600), ("there", 4600), ("their", 4500), ("here", 4800),
            ("were", 4600), ("from", 4800), ("with", 4900), ("without", 4100),
            ("should", 4400), ("would", 4600), ("could", 4500), ("though", 4000),
            ("through", 4100), ("thought", 4100), ("enough", 4000), ("every", 4300),
            ("everyone", 4000), ("everything", 4100), ("something", 4300), ("nothing", 4100),
            ("anything", 4100), ("someone", 4000), ("remember", 4000), ("understand", 3900),
            ("believe", 3900), ("different", 3900), ("important", 4000), ("available", 3900),
            ("tomorrow", 4400), ("together", 3900), ("already", 4200), ("because", 4500),

            // Indian English (en-IN)
            ("colour", 3600), ("organise", 3500), ("realise", 3500), ("centre", 3600),
            ("programme", 3400), ("favour", 3500), ("honour", 3400), ("neighbour", 3400),
            ("travelling", 3400), ("cancelled", 3500), ("cheque", 3300), ("tyre", 3200),
            ("analyse", 3400), ("defence", 3300), ("grey", 3400), ("rupees", 3800),
            ("lakh", 3700), ("crore", 3600), ("tiffin", 3500), ("biryani", 3900),
            ("chai", 4000), ("auto", 3800), ("metro", 3900), ("prepone", 3200),

            // Hinglish & Indian conversational vocabulary
            ("haan", 4500), ("nahi", 4500), ("kya", 4600), ("hai", 4800), ("hain", 4200),
            ("ho", 4400), ("kar", 4300), ("karo", 4300), ("karna", 4100), ("kiya", 4000),
            ("bhai", 4600), ("yaar", 4600), ("bro", 4500), ("acha", 4400), ("accha", 4300),
            ("theek", 4400), ("thik", 4200), ("chalo", 4300), ("kal", 4300), ("aaj", 4400),
            ("abhi", 4400), ("mast", 4200), ("sahi", 4300), ("matlab", 4100), ("bol", 4100),
            ("bolo", 4100), ("sun", 4000), ("suno", 4000), ("dekh", 4100), ("dekho", 4100),
            ("raha", 4100), ("rahi", 4000), ("rahe", 4000), ("gaya", 4100), ("gayi", 4000),
            ("aaya", 4000), ("aaja", 4000), ("jao", 4000), ("lena", 3900), ("dena", 3900),
            ("pata", 4200), ("samajh", 3900), ("bahut", 4100), ("thoda", 4000), ("zyada", 3900),
            ("jaldi", 4100), ("baad", 4100), ("pehle", 4000), ("saath", 4000), ("ghar", 4200),
            ("kaam", 4200), ("paisa", 4000), ("paise", 4000), ("khana", 4100), ("pani", 4000),
            ("namaste", 3900), ("dhanyawad", 3600), ("shukriya", 3700), ("kahan", 4100),
            ("kidhar", 4000), ("kyu", 4100), ("kyun", 4100), ("kaise", 4100), ("kab", 4000),
            ("arre", 4100), ("arey", 4100), ("bas", 4200), ("chhod", 3800), ("milte", 3900),

            // Indian cities, localities & common names (with proper-case mapping)
            ("ameerpet", 3500), ("sanathnagar", 3400), ("hyderabad", 4000), ("secunderabad", 3600),
            ("kukatpally", 3500), ("madhapur", 3500), ("gachibowli", 3500), ("hitech", 3400),
            ("bengaluru", 3900), ("bangalore", 3900), ("mumbai", 4000), ("delhi", 4000),
            ("chennai", 3900), ("kolkata", 3800), ("pune", 3900), ("noida", 3700),
            ("gurugram", 3600), ("gurgaon", 3600), ("ahmedabad", 3600), ("jaipur", 3600),
            ("kochi", 3500), ("vizag", 3500), ("vijayawada", 3400), ("warangal", 3400),
            ("rahul", 3600), ("priya", 3600), ("arjun", 3500), ("ananya", 3400),
            ("rohit", 3500), ("sneha", 3400), ("vikram", 3500), ("karthik", 3500),
            ("abdul", 3500), ("aamir", 3400), ("salman", 3400), ("zoya", 3400),

            // Abbreviations & Indian tech/payments
            ("pls", 3800), ("plz", 3700), ("thx", 3700), ("idk", 3800), ("imo", 3600),
            ("tbh", 3700), ("fyi", 3700), ("asap", 3800), ("brb", 3600), ("omw", 3700),
            ("wfh", 3700), ("otp", 3900), ("upi", 3900), ("emi", 3500), ("gst", 3600),
            ("irctc", 3400), ("swiggy", 3600), ("zomato", 3600), ("rapido", 3500)
        ]

        for (w, freq) in weightedWords {
            let lower = w.lowercased()
            baseFrequencies[lower] = max(baseFrequencies[lower] ?? 0, freq)
            knownLowercasedWords.insert(lower)
        }

        let properNames = [
            "Ameerpet", "Sanathnagar", "Hyderabad", "Secunderabad", "Kukatpally", "Madhapur",
            "Gachibowli", "Bengaluru", "Bangalore", "Mumbai", "Delhi", "Chennai", "Kolkata",
            "Pune", "Noida", "Gurugram", "Gurgaon", "Ahmedabad", "Jaipur", "Kochi", "Vizag",
            "Vijayawada", "Warangal", "Rahul", "Priya", "Arjun", "Ananya", "Rohit", "Sneha",
            "Vikram", "Karthik", "Abdul", "Aamir", "Salman", "Zoya", "Swiggy", "Zomato",
            "Rapido", "IRCTC", "UPI", "OTP", "GST", "EMI", "WFH"
        ]
        for p in properNames {
            properCaseMap[p.lowercased()] = p
        }

        // Common bigrams for next-word prediction and context-aware correction
        bigrams = [
            "on": ["the": 400, "my": 350, "time": 320, "way": 300],
            "in": ["the": 450, "hyderabad": 280, "ameerpet": 240, "sanathnagar": 240, "morning": 220],
            "at": ["the": 400, "home": 360, "office": 340, "ameerpet": 250, "sanathnagar": 250],
            "to": ["the": 450, "be": 380, "go": 340, "see": 300, "work": 280],
            "for": ["the": 420, "you": 360, "me": 320, "dinner": 260, "lunch": 260],
            "are": ["you": 480, "we": 320, "they": 300],
            "how": ["are": 480, "is": 350, "much": 320],
            "thank": ["you": 550],
            "good": ["morning": 480, "night": 450, "evening": 400],
            "kya": ["haal": 350, "kar": 380, "hua": 360, "hai": 420],
            "haan": ["bhai": 380, "yaar": 380, "theek": 360, "bol": 320],
            "theek": ["hai": 480],
            "chalo": ["bye": 300, "theek": 300, "milte": 340],
            "i": ["am": 520, "will": 440, "have": 420, "think": 380, "need": 360]
        ]
    }
}
