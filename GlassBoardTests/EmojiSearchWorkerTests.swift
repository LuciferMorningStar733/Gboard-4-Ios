import XCTest
@testable import GlassBoard

final class EmojiSearchWorkerTests:XCTestCase {
    func testWorkerPreservesExactSearchAndCatalogueIdentity() async {
        let library=UnicodeEmojiLibrary(version:170)
        let other=UnicodeEmojiLibrary(version:151)
        let worker=EmojiSearchWorker()
        var queries=["lol","hasi","pyaaar","skin tone","👍🏽","goodmorning","heart-hands","thums up","chawal","salaam","xyzzy","a",""]
        for (i,row) in library.baseEntries.enumerated() where i%19==0 {
            queries.append(row.n)
        }
        for query in queries where !query.isEmpty {
            let request=EmojiSearchRequest(query:query,library:library)
            let result=await worker.search(request,in:library)
            XCTAssertEqual(result?.results,library.search(query),query)
            XCTAssertTrue(result?.matches(request)==true)
            XCTAssertFalse(result?.matches(EmojiSearchRequest(query:query,library:other))==true)
            XCTAssertFalse(result?.matches(EmojiSearchRequest(query:query+"x",library:library))==true)
            XCTAssertFalse(result?.matches(nil)==true)
        }
        let mismatch=await worker.search(EmojiSearchRequest(query:"lol",library:other),in:library)
        XCTAssertNil(mismatch)
        let empty=await worker.search(EmojiSearchRequest(query:"",library:library),in:library)
        XCTAssertNil(empty)
    }

    func testCancelledQueryCannotPublishAndWorkerRemainsUsable() async {
        let library=UnicodeEmojiLibrary(version:170)
        let worker=EmojiSearchWorker()
        let request=EmojiSearchRequest(query:"skin tone",library:library)
        let cancelled=Task {
            try? await Task.sleep(nanoseconds:5_000_000_000)
            return await worker.search(request,in:library)
        }
        cancelled.cancel()
        let discarded=await cancelled.value
        XCTAssertNil(discarded)
        let latest=EmojiSearchRequest(query:"chai",library:library)
        let result=await worker.search(latest,in:library)
        XCTAssertEqual(result?.results,library.search("chai"))
        XCTAssertTrue(result?.matches(latest)==true)
        XCTAssertFalse(result?.matches(request)==true)
    }

    func testConcurrentQueriesNeverChangeResultOrder() async {
        let library=UnicodeEmojiLibrary(version:170)
        let worker=EmojiSearchWorker()
        let inputs=["a","e","skin tone","thums up","xyzzy","pyaar","chai","lol","👍🏽","computer","flag"]
        let expected=inputs.map(library.search)
        await withTaskGroup(of:(Int,EmojiSearchSnapshot?).self) { group in
            for (i,query) in inputs.enumerated() {
                group.addTask {
                    (i,await worker.search(EmojiSearchRequest(query:query,library:library),in:library))
                }
            }
            for await (i,snapshot) in group {
                XCTAssertEqual(snapshot?.results,expected[i])
                XCTAssertTrue(snapshot?.matches(EmojiSearchRequest(query:inputs[i],library:library))==true)
            }
        }
    }
}
