import Foundation

/// Snapshot identity is exact query + the current drawer-owned catalogue.
/// The snapshot never retains the catalogue itself.
struct EmojiSearchRequest:Equatable, Sendable {
    let query:String
    let catalogue:UUID

    init(query:String,library:UnicodeEmojiLibrary) {
        self.query=query
        self.catalogue=library.searchIdentity
    }
}

struct EmojiSearchSnapshot:Sendable {
    let request:EmojiSearchRequest
    let results:[String]

    func matches(_ current:EmojiSearchRequest?) -> Bool {
        current==request
    }
}

/// One serial search worker per visible drawer. Existing search is immutable
/// and bounded, off the main actor. Coalescing/cancellation in the caller
/// prevents obsolete queries from repopulating the visible suggestion grid.
/// No retained result, catalogue, or shared process-wide cache.
actor EmojiSearchWorker {
    func search(_ request:EmojiSearchRequest, in library:UnicodeEmojiLibrary) -> EmojiSearchSnapshot? {
        guard !Task.isCancelled,request.catalogue==library.searchIdentity,
              !request.query.isEmpty else{return nil}
        let results=library.search(request.query)
        guard !Task.isCancelled else{return nil}
        return EmojiSearchSnapshot(request:request,results:results)
    }
}
