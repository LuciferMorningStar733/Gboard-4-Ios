import Foundation

public struct PersonalWordItem: Codable, Identifiable, Equatable {
    public var id: String { word.lowercased() }
    public var word: String
    public var isPinned: Bool
    public var count: Int
    public var updatedAt: Date

    public init(word: String, isPinned: Bool = false, count: Int = 1, updatedAt: Date = Date()) {
        self.word = word
        self.isPinned = isPinned
        self.count = count
        self.updatedAt = updatedAt
    }
}

public struct RejectedPair: Codable, Hashable {
    public let typed: String
    public let rejected: String
}

public struct BigramEntry: Codable, Hashable {
    public let prev: String
    public let word: String
}

/// 100% local, zero-telemetry on-device adaptive learning persistence.
/// Hydrates the C++17 SymSpell engine on startup and persists learned words,
/// pins, rejections, accepted bigrams, and independent engine toggles.
public final class AdaptiveLearningStore {
    public static let shared = AdaptiveLearningStore()

    private let defaults: UserDefaults
    private let personalKey = "glassboard.adaptive.personalWords.v1"
    private let pendingKey = "glassboard.adaptive.pendingCounts.v1"
    private let rejectionsKey = "glassboard.adaptive.rejections.v1"
    private let bigramsKey = "glassboard.adaptive.bigrams.v1"

    public let autocorrectKey = "glassboard.settings.autocorrect.v1"
    public let swipeKey = "glassboard.settings.swipe.v1"
    public let learningKey = "glassboard.settings.learning.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var autocorrectEnabled: Bool {
        get { defaults.object(forKey: autocorrectKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: autocorrectKey) }
    }

    public var swipeEnabled: Bool {
        get { defaults.object(forKey: swipeKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: swipeKey) }
    }

    public var learningEnabled: Bool {
        get { defaults.object(forKey: learningKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: learningKey) }
    }

    // MARK: - Personal & Learned Words

    public func loadPersonalWords() -> [PersonalWordItem] {
        guard let data = defaults.data(forKey: personalKey),
              let items = try? JSONDecoder().decode([PersonalWordItem].self, from: data) else {
            return []
        }
        return items
    }

    public func saveOrUpdateWord(_ word: String, pinned: Bool? = nil) {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var list = loadPersonalWords()
        let lower = trimmed.lowercased()
        if let idx = list.firstIndex(where: { $0.word.lowercased() == lower }) {
            list[idx].word = trimmed
            if let pinned { list[idx].isPinned = pinned }
            list[idx].count += 1
            list[idx].updatedAt = Date()
        } else {
            list.insert(PersonalWordItem(word: trimmed, isPinned: pinned ?? false, count: 1), at: 0)
        }
        persistPersonalWords(list)
    }

    public func togglePin(word: String) {
        var list = loadPersonalWords()
        let lower = word.lowercased()
        if let idx = list.firstIndex(where: { $0.word.lowercased() == lower }) {
            list[idx].isPinned.toggle()
            persistPersonalWords(list)
        }
    }

    public func editWord(oldWord: String, newWord: String) {
        let trimmed = newWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var list = loadPersonalWords()
        if let idx = list.firstIndex(where: { $0.word.lowercased() == oldWord.lowercased() }) {
            list[idx].word = trimmed
            list[idx].updatedAt = Date()
            persistPersonalWords(list)
        }
    }

    public func deleteWord(_ word: String) {
        let lower = word.lowercased()
        let list = loadPersonalWords().filter { $0.word.lowercased() != lower }
        persistPersonalWords(list)
    }

    /// Observes a typed word at a word boundary. Once seen >= 2 times consistently
    /// (and learning is enabled), promotes it into the persistent personal dictionary.
    @discardableResult
    public func observeTypedWord(_ word: String) -> Bool {
        guard learningEnabled else { return false }
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, trimmed.count <= 32 else { return false }
        let lower = trimmed.lowercased()
        if loadPersonalWords().contains(where: { $0.word.lowercased() == lower }) {
            saveOrUpdateWord(trimmed, pinned: nil)
            return true
        }
        var pending = loadPendingCounts()
        let next = (pending[lower] ?? 0) + 1
        if next >= 2 {
            pending.removeValue(forKey: lower)
            savePendingCounts(pending)
            saveOrUpdateWord(trimmed, pinned: false)
            return true
        } else {
            pending[lower] = next
            savePendingCounts(pending)
            return false
        }
    }

    // MARK: - Rejections & Bigrams

    public func loadRejections() -> [RejectedPair] {
        guard let data = defaults.data(forKey: rejectionsKey),
              let items = try? JSONDecoder().decode([RejectedPair].self, from: data) else {
            return []
        }
        return items
    }

    public func recordRejection(typed: String, rejected: String) {
        guard learningEnabled else { return }
        let pair = RejectedPair(typed: typed.lowercased(), rejected: rejected.lowercased())
        var list = loadRejections()
        if !list.contains(pair) {
            list.append(pair)
            if list.count > 500 { list.removeFirst(list.count - 500) }
            if let data = try? JSONEncoder().encode(list) {
                defaults.set(data, forKey: rejectionsKey)
            }
        }
    }

    public func loadBigrams() -> [BigramEntry: Int] {
        guard let data = defaults.data(forKey: bigramsKey),
              let items = try? JSONDecoder().decode([BigramEntry: Int].self, from: data) else {
            return [:]
        }
        return items
    }

    public func recordBigram(prev: String, word: String) {
        guard learningEnabled, !prev.isEmpty, !word.isEmpty else { return }
        var map = loadBigrams()
        let key = BigramEntry(prev: prev.lowercased(), word: word.lowercased())
        map[key] = (map[key] ?? 0) + 1
        if let data = try? JSONEncoder().encode(map) {
            defaults.set(data, forKey: bigramsKey)
        }
    }

    public func clearAll() {
        defaults.removeObject(forKey: personalKey)
        defaults.removeObject(forKey: pendingKey)
        defaults.removeObject(forKey: rejectionsKey)
        defaults.removeObject(forKey: bigramsKey)
    }

    private func persistPersonalWords(_ list: [PersonalWordItem]) {
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: personalKey)
        }
    }

    private func loadPendingCounts() -> [String: Int] {
        guard let data = defaults.data(forKey: pendingKey),
              let dict = try? JSONDecoder().decode([String: Int].self, from: data) else {
            return [:]
        }
        return dict
    }

    private func savePendingCounts(_ dict: [String: Int]) {
        if let data = try? JSONEncoder().encode(dict) {
            defaults.set(data, forKey: pendingKey)
        }
    }
}
