import Foundation
import UIKit
import UniformTypeIdentifiers
import CryptoKit

public enum ClipboardItemKind: String, Codable {
    case text
    case image
}

public struct ClipboardSnippet: Codable, Identifiable, Equatable {
    public let id: UUID
    public let kind: ClipboardItemKind
    public let text: String?
    public let imageFilename: String?
    // Optional for records made by older versions. Digest is local only.
    public let imageDigest: String?
    public var folder:String?
    public var pinned: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: ClipboardItemKind = .text,
        text: String? = nil,
        imageFilename: String? = nil,
        imageDigest: String? = nil,
        pinned: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFilename = imageFilename
        self.imageDigest = imageDigest
        self.pinned = pinned
        self.createdAt = createdAt
    }
    var isGIF:Bool {kind == .image && imageFilename?.lowercased().hasSuffix(".gif")==true}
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
        let kind=item.isGIF ? "image photo gif animation" : item.kind == .image ? "image photo" : "text"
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
    // Preserve the original pixels. ImageIO reads metadata here, and the
    // drawer requests a small thumbnail only when one is on screen.
    func saveEncodedImage(_ data:Data)->ClipboardSnippet? {
        guard let reservation=GIFMediaValidation.reserveOnline(12*1024*1024) else{return nil}
        defer {GIFMediaValidation.releaseOnline(reservation)}
        return saveEncodedImage(data,reservation:reservation)
    }

    // Callers holding a media reservation reuse it; no double admission.
    private func saveEncodedImage(_ data:Data,reservation:UInt64)->ClipboardSnippet? {
        guard !data.isEmpty,data.count<=4_000_000,
              GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024),
              !GIFMediaValidation.hasGIFHeader(data) || GIFMediaValidation.validGIF(data),
              let source=CGImageSourceCreateWithData(data as CFData,[kCGImageSourceShouldCache:false] as CFDictionary),
              let raw=CGImageSourceGetType(source),let type=UTType(raw as String),
              [UTType.gif,.heic,.jpeg,.png,.webP].contains(type),
              type != .gif || GIFMediaValidation.validGIF(data),
              let ext=type.preferredFilenameExtension,
              let meta=CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any],
              let width=meta[kCGImagePropertyPixelWidth] as? Int,let height=meta[kCGImagePropertyPixelHeight] as? Int,
              width>0,height>0,width<=6_000_000/height else {return nil}
        var list=loadSnippets()
        // Re-capturing an identical local GIF must not make another file or
        // displace a different saved item. New records have optional digests;
        // no scan or eager migration of old images.
        let digest=type == .gif ? SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined():nil
        if let digest,let i=list.firstIndex(where:{$0.isGIF && $0.imageDigest==digest}),
           let name=list[i].imageFilename,name.hasSuffix(".gif"),
           UUID(uuidString:String(name.dropLast(4))) != nil {
            let old=list[i],url=imageDir.appendingPathComponent(name)
            // Filename is app-generated. Verify bytes instead of trusting
            // stale metadata; if the local file was purged, restore the same
            // explicit capture without losing its pin or folder.
            let existing=boundedEncodedData(name)
            if existing != data {
                do {try data.write(to:url,options:[.atomic,.completeFileProtection])}
                catch {return nil}
            }
            var refreshed=ClipboardSnippet(id:old.id,kind:.image,imageFilename:name,imageDigest:digest,pinned:old.pinned,createdAt:now())
            refreshed.folder=old.folder
            list.remove(at:i);list.insert(refreshed,at:0);trimAndPersist(&list)
            return refreshed
        }
        let name=UUID().uuidString+"."+ext
        do {try data.write(to:imageDir.appendingPathComponent(name),options:[.atomic,.completeFileProtection])}
        catch {return nil}
        let item=ClipboardSnippet(kind:.image,imageFilename:name,imageDigest:digest,createdAt:now())
        list.insert(item,at:0)
        trimAndPersist(&list)
        return item
    }

    /// Manual capture or explicitly enabled foreground history.
    /// Returns captured item or nil if Full Access is OFF or pasteboard is empty.
    @discardableResult
    static func preferredCaptureType(_ available:Set<String>,allowGIF:Bool)->UTType? {
        // A foreground auto-history capture cannot save a GIF (including a
        // still representation advertised alongside it). GIF storage always
        // requires an explicit capture action.
        if !allowGIF && available.contains(UTType.gif.identifier){return nil}
        let types:[UTType]=[.gif,.heic,.jpeg,.png,.webP]
        return types.first(where:{available.contains($0.identifier)})
    }
    public func captureSystemPasteboardOnTap(hasFullAccess: Bool,allowGIF:Bool = true) -> ClipboardSnippet? {
        guard hasFullAccess else { return nil }
        let board=UIPasteboard.general
        let available=Set(board.types)
        if !allowGIF && available.contains(UTType.gif.identifier){return nil}
        // Ask only for an advertised encoded representation. Asking for
        // UIImage then jpegData can inflate a screenshot into multiple buffers.
        if board.hasImages || available.contains(UTType.gif.identifier) {
            guard let type=Self.preferredCaptureType(available,allowGIF:allowGIF),
                  let reservation=GIFMediaValidation.reserveOnline(12*1024*1024) else{return nil}
            defer {GIFMediaValidation.releaseOnline(reservation)}
            guard let data=board.data(forPasteboardType:type.identifier) else{return nil}
            return saveEncodedImage(data,reservation:reservation)
        }
        if let txt = board.string, txt.utf8.count<=32768, !txt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard Self.saveable(txt) else { return nil }
            saveText(txt)
            return loadSnippets().first
        }
        return nil
    }

    /// Explicit GIF drawer capture: ask only for advertised GIF bytes.
    /// Never fall back to another image representation or clipboard text.
    func captureGIFOnTap(hasFullAccess:Bool)->ClipboardSnippet? {
        guard hasFullAccess,let reservation=GIFMediaValidation.reserveOnline(12*1024*1024) else{return nil}
        defer {GIFMediaValidation.releaseOnline(reservation)}
        let board=UIPasteboard.general
        guard board.contains(pasteboardTypes:[UTType.gif.identifier]),
              let data=board.data(forPasteboardType:UTType.gif.identifier),
              GIFMediaValidation.validGIF(data) else{return nil}
        return saveEncodedImage(data,reservation:reservation)
    }

    /// Places a stored image back onto UIPasteboard so the user can tap Paste in the host app.
    public func copyImageToPasteboard(_ item: ClipboardSnippet, hasFullAccess: Bool) -> Bool {
        guard hasFullAccess else { return false }
        guard item.kind == .image,let name=item.imageFilename,
              let type=UTType(filenameExtension:(name as NSString).pathExtension),type.conforms(to:.image),
              let reservation=GIFMediaValidation.reserveOnline(12*1024*1024) else{return false}
        defer {GIFMediaValidation.releaseOnline(reservation)}
        guard let data=boundedEncodedData(name),
              type != .gif || GIFMediaValidation.validGIF(data),
              GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024) else{return false}
        UIPasteboard.general.setData(data,forPasteboardType:type.identifier)
        return true
    }

    // Check the on-disk size before a bounded read and afterwards.
    // A purged, replaced or oversized cache file falls back to its label.
    private func boundedEncodedData(_ name:String)->Data? {
        let url=imageDir.appendingPathComponent(name)
        guard let values=try? url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey]),
              values.isRegularFile==true,let size=values.fileSize,(1...4_000_000).contains(size),
              let handle=try? FileHandle(forReadingFrom:url) else{return nil}
        defer {try? handle.close()}
        // Never ask Foundation for an unbounded read if the file grows after
        // the size check; reject a short or changed-length read.
        guard let data=try? handle.read(upToCount:size+1),data.count==size else{return nil}
        return data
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
        guard let reservation=GIFMediaValidation.reserveOnline(8*1024*1024) else{return nil}
        defer {GIFMediaValidation.releaseOnline(reservation)}
        return thumbnail(item,reservation:reservation)
    }

    // Visible tiles may briefly wait for admission, then reuse their token.
    func thumbnail(_ item:ClipboardSnippet,reservation:UInt64) -> UIImage? {
        guard item.kind == .image,let name=item.imageFilename,
              GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024),
              let data=boundedEncodedData(name),
              !GIFMediaValidation.hasGIFHeader(data) || GIFMediaValidation.validGIF(data),
              GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024),
              let source=CGImageSourceCreateWithData(data as CFData,[kCGImageSourceShouldCache:false] as CFDictionary),
              GIFMediaValidation.boundedProperties(source,maxPixels:6_000_000),
              GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024),
              let thumb=CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:200
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage:thumb)
    }
}
