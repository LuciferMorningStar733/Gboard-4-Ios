import Foundation

public struct ClipboardSnippet: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var text: String
    public var isPinned: Bool
    public let createdAt: Date

    public init(id: UUID = UUID(), text: String, isPinned: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.text = text
        self.isPinned = isPinned
        self.createdAt = createdAt
    }
}

/// Local-only snippet and clipboard history store.
/// No background polling, no cloud sync, no analytics.
public final class ClipboardStore {
    public private(set) var snippets: [ClipboardSnippet] = []
    private let defaults: UserDefaults
    private let storageKey = "liquidboard.clipboardSnippets.v1"
    public let maxUnpinnedCount: Int
    public let retentionDays: Int

    public init(defaults: UserDefaults = .standard, maxUnpinnedCount: Int = 25, retentionDays: Int = 7) {
        self.defaults = defaults
        self.maxUnpinnedCount = maxUnpinnedCount
        self.retentionDays = retentionDays
        load()
        pruneExpired()
    }

    public func addSnippet(_ text: String, pinned: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let idx = snippets.firstIndex(where: { $0.text == trimmed }) {
            var existing = snippets.remove(at: idx)
            existing.isPinned = existing.isPinned || pinned
            snippets.insert(existing, at: 0)
        } else {
            snippets.insert(ClipboardSnippet(text: trimmed, isPinned: pinned), at: 0)
        }
        enforceLimit()
        save()
    }

    public func togglePin(id: UUID) {
        guard let idx = snippets.firstIndex(where: { $0.id == id }) else { return }
        snippets[idx].isPinned.toggle()
        save()
    }

    public func delete(id: UUID) {
        snippets.removeAll { $0.id == id }
        save()
    }

    public func clearAll() {
        snippets.removeAll()
        save()
    }

    public func pruneExpired(now: Date = Date()) {
        let cutoff = now.addingTimeInterval(-Double(retentionDays) * 86400.0)
        snippets.removeAll { !$0.isPinned && $0.createdAt < cutoff }
        save()
    }

    private func enforceLimit() {
        let pinned = snippets.filter(\.isPinned)
        let unpinned = Array(snippets.filter { !$0.isPinned }.prefix(maxUnpinnedCount))
        snippets = pinned + unpinned
    }

    private func save() {
        if let data = try? JSONEncoder().encode(snippets) {
            defaults.set(data, forKey: storageKey)
        }
    }

    private func load() {
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([ClipboardSnippet].self, from: data) {
            snippets = decoded
        }
    }
}
