import Foundation
import UIKit

public enum ClipboardItemKind: String, Codable {
    case text
    case image
}

public struct ClipboardItem: Codable, Identifiable, Equatable {
    public let id: UUID
    public let kind: ClipboardItemKind
    public let text: String?
    public let imageFileName: String?
    public let imageWidth: Int?
    public let imageHeight: Int?
    public var pinned: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: ClipboardItemKind = .text,
        text: String? = nil,
        imageFileName: String? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        pinned: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFileName = imageFileName
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.pinned = pinned
        self.createdAt = createdAt
    }
}

public typealias ClipboardSnippet = ClipboardItem

/// Free local clipboard & pinned snippet/image store.
/// Zero background polling, zero network sync, respects iOS paste prompts.
public final class LocalClipboardStore {
    private let defaults: UserDefaults
    private let storageKey = "glassboard.clipboard.items.v2"
    private let legacyStorageKey = "glassboard.clipboard.snippets.v1"
    private let retentionSeconds: TimeInterval = 24 * 3600
    public let imageDirectoryURL: URL

    public init(defaults: UserDefaults = .standard, imageDirectoryURL: URL? = nil) {
        self.defaults = defaults
        if let dir = imageDirectoryURL {
            self.imageDirectoryURL = dir
        } else {
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.imageDirectoryURL = caches.appendingPathComponent("GlassBoardClipboard", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: self.imageDirectoryURL, withIntermediateDirectories: true)
    }

    public func loadItems(now: Date = Date()) -> [ClipboardItem] {
        var decoded: [ClipboardItem] = []
        if let data = defaults.data(forKey: storageKey),
           let items = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            decoded = items
        } else if let legacyData = defaults.data(forKey: legacyStorageKey),
                  let legacy = try? JSONDecoder().decode([ClipboardItem].self, from: legacyData) {
            decoded = legacy
        }

        let cutoff = now.addingTimeInterval(-retentionSeconds)
        var valid: [ClipboardItem] = []
        var changed = false
        for item in decoded {
            if item.pinned || item.createdAt >= cutoff {
                valid.append(item)
            } else {
                changed = true
                if let fileName = item.imageFileName {
                    try? FileManager.default.removeItem(at: imageDirectoryURL.appendingPathComponent(fileName))
                }
            }
        }
        if changed {
            persist(valid)
        }
        return valid
    }

    public func loadSnippets() -> [ClipboardItem] {
        loadItems()
    }

    public func saveSnippet(_ text: String, pinned: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var list = loadItems().filter { $0.text != trimmed }
        list.insert(ClipboardItem(kind: .text, text: trimmed, pinned: pinned), at: 0)
        if list.count > 30 {
            list = Array(list.prefix(30))
        }
        persist(list)
    }

    @discardableResult
    public func saveImage(_ image: UIImage, pinned: Bool = false) -> ClipboardItem? {
        guard let pngData = image.pngData() ?? image.jpegData(compressionQuality: 0.85) else { return nil }
        let fileName = "clip_\(UUID().uuidString).png"
        let url = imageDirectoryURL.appendingPathComponent(fileName)
        do {
            try pngData.write(to: url, options: .atomic)
        } catch {
            return nil
        }
        let item = ClipboardItem(
            kind: .image,
            imageFileName: fileName,
            imageWidth: Int(image.size.width),
            imageHeight: Int(image.size.height),
            pinned: pinned
        )
        var list = loadItems()
        list.insert(item, at: 0)
        if list.count > 30 {
            let dropped = list.suffix(from: 30)
            for d in dropped {
                if let f = d.imageFileName {
                    try? FileManager.default.removeItem(at: imageDirectoryURL.appendingPathComponent(f))
                }
            }
            list = Array(list.prefix(30))
        }
        persist(list)
        return item
    }

    public func loadImage(for item: ClipboardItem) -> UIImage? {
        guard item.kind == .image, let fileName = item.imageFileName else { return nil }
        let url = imageDirectoryURL.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    public func togglePin(id: UUID) {
        var list = loadItems()
        if let idx = list.firstIndex(where: { $0.id == id }) {
            list[idx].pinned.toggle()
            persist(list)
        }
    }

    public func deleteItem(id: UUID) {
        var list = loadItems()
        if let idx = list.firstIndex(where: { $0.id == id }) {
            let removed = list.remove(at: idx)
            if let fileName = removed.imageFileName {
                try? FileManager.default.removeItem(at: imageDirectoryURL.appendingPathComponent(fileName))
            }
            persist(list)
        }
    }

    public func clearAll() {
        let list = loadItems()
        for item in list {
            if let fileName = item.imageFileName {
                try? FileManager.default.removeItem(at: imageDirectoryURL.appendingPathComponent(fileName))
            }
        }
        defaults.removeObject(forKey: storageKey)
        defaults.removeObject(forKey: legacyStorageKey)
    }

    /// Reads UIPasteboard ONLY on explicit user tap (never polled in background).
    /// Supports both images and text when Allow Full Access is ON.
    @discardableResult
    public func captureFromSystemPasteboardOnTap(hasFullAccess: Bool) -> ClipboardItem? {
        guard hasFullAccess else { return nil }
        if let img = UIPasteboard.general.image {
            return saveImage(img, pinned: false)
        }
        if let text = UIPasteboard.general.string {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            saveSnippet(trimmed, pinned: false)
            return loadItems().first
        }
        return nil
    }

    public func copyImageToPasteboard(_ item: ClipboardItem, hasFullAccess: Bool) -> Bool {
        guard hasFullAccess, let img = loadImage(for: item) else { return false }
        UIPasteboard.general.image = img
        return true
    }

    public func readSystemPasteboardOnTap(hasFullAccess: Bool) -> String? {
        guard hasFullAccess else { return nil }
        return UIPasteboard.general.string
    }

    private func persist(_ list: [ClipboardItem]) {
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
