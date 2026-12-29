import SwiftUI
import UIKit

/// A small still only while visible. No decode inside view body or animation
/// playback. The same admission ledger covers online and local media.
struct LocalMediaPreviewTile:View {
    let item:ClipboardSnippet
    let store:LocalClipboardStore
    let fill:Bool
    @State private var thumbnail:UIImage?
    init(item:ClipboardSnippet,store:LocalClipboardStore,fill:Bool=false) {
        self.item=item
        self.store=store
        self.fill=fill
    }
    var body:some View {
        Group {
            if let thumbnail {
                Image(uiImage:thumbnail).resizable().aspectRatio(contentMode:fill ? .fill : .fit)
            } else {
                Label(item.isGIF ? "GIF" : "Image",systemImage:"photo").font(.caption2)
            }
        }.task(id:item.id){
            guard !Task.isCancelled,thumbnail==nil,
                  let reservation=await GIFMediaValidation.reservePreview() else{return}
            defer {GIFMediaValidation.releaseOnline(reservation)}
            guard !Task.isCancelled else{return}
            let image=store.thumbnail(item,reservation:reservation)
            guard !Task.isCancelled else{return}
            thumbnail=image
        }.onDisappear{thumbnail=nil}
    }
}
