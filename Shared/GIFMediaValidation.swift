import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Media validation only on explicit drawer actions. The native container
/// parser never decodes animation frames or allocates an image buffer.
enum GIFMediaValidation {
    static func hasHeadroom(_ bytes:Int)->Bool {
        let available=Int(clamping:GBMemoryHeadroom())
        // os_proc_available_memory may report zero in an unconstrained app
        // process (including hosted tests). In the extension, unknown means
        // fail closed rather than attempting an extra image allocation.
        return available>=bytes || (available==0 && Bundle.main.bundleURL.pathExtension != "appex")
    }
    // Reserve before network suspension or local media reads and retain through decoding
    // or pasteboard copy. Headroom can change, so recheck with other in-flight
    // reservations before the final allocation. A hosted app's unknown
    // headroom retains its existing test-only allowance, not the extension's.
    static func reserveOnline(_ bytes:Int)->UInt64? {
        guard bytes>0 else{return nil}
        let token=gb_gif_reserve(bytes,GBMemoryHeadroom(),Bundle.main.bundleURL.pathExtension != "appex")
        return token==0 ? nil:token
    }
    static func canContinueOnline(_ token:UInt64,bytes:Int)->Bool {
        guard bytes>0 else{return false}
        return gb_gif_can_continue(token,bytes,GBMemoryHeadroom(),Bundle.main.bundleURL.pathExtension != "appex")
    }
    static func releaseOnline(_ token:UInt64){gb_gif_release(token)}
    // Brief, cancellation-aware admission retry only while a visible preview
    // is waiting for other requests. Real low headroom falls back immediately
    // to its title. The retry never creates a network task or holds a token.
    static func reservePreview(
        acquire:()->UInt64? = {GIFMediaValidation.reserveOnline(8*1024*1024)},
        room:()->Bool = {GIFMediaValidation.hasHeadroom(8*1024*1024)},
        pause:() async throws->Void = {try await Task.sleep(nanoseconds:250_000_000)}
    ) async -> UInt64? {
        for attempt in 0...12 {
            guard !Task.isCancelled else{return nil}
            if let token=acquire(){return token}
            guard attempt<12,room() else{return nil}
            do {try await pause()}catch{return nil}
        }
        return nil
    }
    static func hasGIFHeader(_ data:Data)->Bool {
        data.starts(with:[UInt8(0x47),0x49,0x46])
    }
    static func validGIF(_ data:Data)->Bool {
        data.withUnsafeBytes { bytes in
            gb_gif_plausible(bytes.bindMemory(to:UInt8.self).baseAddress,bytes.count)
        }
    }
    static func boundedProperties(_ source:CGImageSource,maxPixels:Int)->Bool {
        guard CGImageSourceGetCount(source)>0,
              let meta=CGImageSourceCopyPropertiesAtIndex(source,0,[kCGImageSourceShouldCache:false] as CFDictionary) as? [CFString:Any],
              let width=meta[kCGImagePropertyPixelWidth] as? Int,
              let height=meta[kCGImagePropertyPixelHeight] as? Int,
              width>0,height>0,width<=4096,height<=4096,width<=maxPixels/height else{return false}
        return true
    }
    /// A still rendition can be JPEG/PNG/WebP/GIF. Validate declared image
    /// dimensions before asking ImageIO for even a tiny thumbnail.
    static func previewSource(_ data:Data)->CGImageSource? {
        guard !data.isEmpty,data.count<=220_000,
              !hasGIFHeader(data) || validGIF(data),
              let source=CGImageSourceCreateWithData(data as CFData,[kCGImageSourceShouldCache:false] as CFDictionary),
              let raw=CGImageSourceGetType(source),let type=UTType(raw as String),
              [UTType.jpeg,.png,.webP,.gif,.heic].contains(type),
              type != .gif || validGIF(data),
              boundedProperties(source,maxPixels:2_000_000) else{return nil}
        return source
    }
}
