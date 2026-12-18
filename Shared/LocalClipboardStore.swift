import Foundation
import UIKit

public enum ClipboardItemKind: String, Codable {
    case text
    case image
}

public struct ClipboardSnippet: Codable, Identifiable, Equatable {
    public let id: UUID
    public let kind: ClipboardItemKind
    public let text: String?
    public let imageFilename: String?
    public var folder:String?
    public var pinned: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: ClipboardItemKind = .text,
        text: String? = nil,
        imageFilename: String? = nil,
        pinned: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFilename = imageFilename
        self.pinned = pinned
        self.createdAt = createdAt
    }
}

/// Free local clipboard history supporting BOTH text and images.
/// Zero background polling, zero cloud sync, respects iOS paste permissions.
/// Note: On iOS, third-party keyboard extensions can insert text directly via `textDocumentProxy`,
/// while pasting images copies the image to `UIPasteboard.general.image` (requires Allow Full Access).
public final class LocalClipboardStore {
    private let defaults: UserDefaults
    private let storageKey = "glassboard.clipboard.history.v2"
    static let folders=["Inbox","Work","Personal","Links","Tech"]
    var hours:Int {
        get {let h=defaults.integer(forKey:"clipHours");return [1,6,24,72,168].contains(h) ? h : 24}
        set {if [1,6,24,72,168].contains(newValue) {defaults.set(newValue,forKey:"clipHours")}}
    }
    private var retentionSeconds: TimeInterval {TimeInterval(hours)*3600}
    func move(_ id:UUID,to folder:String){
        var list=loadSnippets()
        guard Self.folders.contains(folder),let i=list.firstIndex(where:{$0.id==id}) else {return}
        list[i].folder=folder
        persist(list)
    }
    static func matches(_ item:ClipboardSnippet,_ folder:String,_ query:String)->Bool {
        let name=item.folder ?? "Inbox"
        let kind=item.kind == .image ? "image photo" : "text"
        let label=(item.text ?? "")+" "+name+" "+kind
        return (folder=="All" || folder==name || (folder=="Pinned" && item.pinned)) &&
            (query.isEmpty || label.localizedCaseInsensitiveContains(query))
    }
    private let maxItems = 30
    private let imageDir: URL

    private let now: () -> Date
    public init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.now = now
        self.defaults = defaults
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.imageDir = caches.appendingPathComponent("GlassBoardClipboardImages", isDirectory: true)
        try? FileManager.default.createDirectory(at: imageDir, withIntermediateDirectories: true)
    }

    public func loadSnippets() -> [ClipboardSnippet] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ClipboardSnippet].self, from: data) else {
            return []
        }
        let cutoff = now().addingTimeInterval(-retentionSeconds)
        var kept: [ClipboardSnippet] = []
        for item in decoded {
            if item.pinned || item.createdAt >= cutoff {
                kept.append(item)
            } else if let fn = item.imageFilename {
                try? FileManager.default.removeItem(at: imageDir.appendingPathComponent(fn))
            }
        }
        if kept.count != decoded.count { persist(kept) }
        return kept
    }

    public func saveText(_ text: String, pinned: Bool = false) {
        let trimmed = String(text.prefix(8192))
        guard !trimmed.isEmpty else { return }
        let saved = loadSnippets()
        guard !trimmed.hasPrefix("GBFit-"), !trimmed.hasPrefix("GBRelay:"), !trimmed.hasPrefix("GB3-") else { return }
        var list = saved.filter { !($0.kind == .text && $0.text == trimmed) }
        let pinned = pinned || saved.contains { $0.text == trimmed && $0.pinned }
        var clip=ClipboardSnippet(kind:.text,text:trimmed,pinned:pinned)
        clip.folder=saved.first{$0.text==trimmed}?.folder
        list.insert(clip,at:0)
        trimAndPersist(&list)
    }

    public func saveImage(_ image: UIImage, pinned: Bool = false) -> ClipboardSnippet? {
        guard image.size.width * image.size.height * image.scale * image.scale <= 6000000, let data = image.jpegData(compressionQuality: 0.82) else { return nil }
        let id = UUID()
        let filename = "\(id.uuidString).jpg"
        let fileURL = imageDir.appendingPathComponent(filename)
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            return nil
        }
        var list = loadSnippets()
        let item = ClipboardSnippet(id: id, kind: .image, imageFilename: filename, pinned: pinned)
        list.insert(item, at: 0)
        trimAndPersist(&list)
        return item
    }

    public func loadImage(for item: ClipboardSnippet) -> UIImage? {
        guard item.kind == .image, let fn = item.imageFilename else { return nil }
        let url = imageDir.appendingPathComponent(fn)
        return UIImage(contentsOfFile: url.path)
    }

    public func togglePin(id: UUID) {
        var list = loadSnippets()
        if let idx = list.firstIndex(where: { $0.id == id }) {
            list[idx].pinned.toggle()
            persist(list)
        }
    }

    public func deleteItem(id: UUID) {
        var list = loadSnippets()
        if let idx = list.firstIndex(where: { $0.id == id }) {
            if let fn = list[idx].imageFilename {
                try? FileManager.default.removeItem(at: imageDir.appendingPathComponent(fn))
            }
            list.remove(at: idx)
            persist(list)
        }
    }

    public func clearAll() {
        defaults.removeObject(forKey: storageKey)
        if let files = try? FileManager.default.contentsOfDirectory(at: imageDir, includingPropertiesForKeys: nil) {
            for f in files { try? FileManager.default.removeItem(at: f) }
        }
    }

    static func saveable(_ raw:String)->Bool {
        let trimmed=raw.trimmingCharacters(in:.whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.range(of:#"(?i)GBFit-|GBRelay:|GB3-|password|passcode|secret|api[ _-]?key|bearer|\b(?:otp|pin)\b|(?:\d[ .-]?){4}|[a-z0-9_+/-]{20,}"#,options:.regularExpression)==nil
    }
    /// Manual capture or explicitly enabled foreground history.
    /// Returns captured item or nil if Full Access is OFF or pasteboard is empty.
    @discardableResult
    public func captureSystemPasteboardOnTap(hasFullAccess: Bool) -> ClipboardSnippet? {
        guard hasFullAccess else { return nil }
        if let data = UIPasteboard.general.data(forPasteboardType:"com.compuserve.gif"),
           data.count <= 4000000, data.starts(with: Data("GIF8".utf8)) {
            let name = UUID().uuidString + ".gif"
            let url = imageDir.appendingPathComponent(name)
            do { try data.write(to:url,options:[.atomic,.completeFileProtection]) } catch { return nil }
            let item = ClipboardSnippet(kind:.image,imageFilename:name)
            var list = loadSnippets()
            list.insert(item,at:0)
            trimAndPersist(&list)
            return item
        }
        if let img = UIPasteboard.general.image {
            return saveImage(img)
        }
        if let txt = UIPasteboard.general.string, !txt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard Self.saveable(txt) else { return nil }
            saveText(txt)
            return loadSnippets().first
        }
        return nil
    }

    /// Places a stored image back onto UIPasteboard so the user can tap Paste in the host app.
    public func copyImageToPasteboard(_ item: ClipboardSnippet, hasFullAccess: Bool) -> Bool {
        guard hasFullAccess else { return false }
        if let name = item.imageFilename, name.hasSuffix(".gif"),
           let data = try? Data(contentsOf:imageDir.appendingPathComponent(name)) {
            UIPasteboard.general.setData(data,forPasteboardType:"com.compuserve.gif")
            return true
        }
        guard let img = loadImage(for: item) else { return false }
        UIPasteboard.general.image = img
        return true
    }

    private func trimAndPersist(_ list: inout [ClipboardSnippet]) {
        if list.count > maxItems {
            list = list.filter { $0.pinned } + list.filter { !$0.pinned }
            let dropped = list.suffix(from: maxItems)
            for d in dropped {
                if let fn = d.imageFilename {
                    try? FileManager.default.removeItem(at: imageDir.appendingPathComponent(fn))
                }
            }
            list = Array(list.prefix(maxItems))
        }
        persist(list)
    }

    private func persist(_ list: [ClipboardSnippet]) {
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: storageKey)
        }
    }
}

import ImageIO
extension LocalClipboardStore {
    func thumbnail(_ item:ClipboardSnippet) -> UIImage? {
        guard let name = item.imageFilename,
              let source = CGImageSourceCreateWithURL(imageDir.appendingPathComponent(name) as CFURL,nil),
              let thumb = CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:200
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage:thumb)
    }
}
