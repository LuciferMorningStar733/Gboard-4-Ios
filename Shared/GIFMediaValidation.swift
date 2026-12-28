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
