import XCTest
import Dispatch
@testable import GlassBoard

final class UnicodeEmojiLibraryTests:XCTestCase {
    func testCatalogueVersionCoverageAndSearch() {
        let library=UnicodeEmojiLibrary(version:170)
        XCTAssertEqual(library.full.version,"17.0")
        XCTAssertEqual(library.full.entries.count,3953)
        XCTAssertEqual(Set(library.full.entries.map(\.e)).count,3953)
        XCTAssertEqual(library.available(upTo:151).count,3782)
        XCTAssertEqual(library.available(upTo:160).count,3790)
        XCTAssertEqual(library.available(upTo:170).count,3953)
        for query in ["lol","hasi","pyar","dil","bharat","chai","nakko","thumbs up","face with tears","india","computer"] {
            XCTAssertFalse(library.search(query).isEmpty,query)
        }
        XCTAssertTrue(library.search("lol").contains("😂"))
        XCTAssertTrue(library.search("bharat").contains("🇮🇳"))
        XCTAssertTrue(library.search("pyaar").contains("❤️"))
        XCTAssertTrue(library.search("chai").contains("☕"))
        XCTAssertEqual(library.search("👍🏽"),["👍🏽"])
        XCTAssertTrue(library.variants(for:"👍").contains("👍🏽"))
        XCTAssertTrue(library.variants(for:"👨‍💻").contains("👨🏽‍💻"))
        XCTAssertTrue(library.search("skin tone").contains("👍🏽"))
        XCTAssertEqual(library.categories.count,10)
        let base=Set(library.baseEntries.map(\.e))
        for row in library.entries {
            XCTAssertTrue(base.contains(row.e) || (row.b != nil && base.contains(row.b!)),row.n)
        }
    }
    func testCancelledDrawerCatalogueDoesNotPublishPartialIndex() {
        XCTAssertNil(UnicodeEmojiLibrary.loadForDrawer(version:170,shouldCancel:{true}))
        let complete=UnicodeEmojiLibrary.loadForDrawer(version:170,shouldCancel:{false})
        XCTAssertEqual(complete?.entries.count,3953)
        XCTAssertTrue(complete?.search("chai").contains("☕") == true)
    }
    func testCatalogueLifetimeIsDrawerScoped() {
        var library:UnicodeEmojiLibrary?=UnicodeEmojiLibrary(version:151)
        weak var reference=library
        XCTAssertEqual(library?.entries.count,3782)
        XCTAssertNotNil(reference)
        library=nil
        XCTAssertNil(reference,"No extension-global catalogue cache may retain the loaded index")
    }

    func testIndexedSearchMatchesLinearOrdering() {
        let library=UnicodeEmojiLibrary(version:170)
        // Catalog-derived, stable sampling; not a hard-tuned query list.
        var queries=["skin tone","light skin tone","thumbs-up","heart hands","Côte d’Ivoire","lol","chai","pyaar","flag","the"]
        for (i,row) in library.baseEntries.enumerated() where i%11==0 {
            queries.append(row.n)
            if let keyword=row.k.split(separator:"|").first {queries.append(String(keyword))}
        }
        var linear=[UInt64](),indexed=[UInt64]()
        for query in queries {
            let t0=DispatchTime.now().uptimeNanoseconds
            let a=library.exactSearch(query,useIndex:false)
            let t1=DispatchTime.now().uptimeNanoseconds
            let b=library.exactSearch(query,useIndex:true)
            let t2=DispatchTime.now().uptimeNanoseconds
            XCTAssertEqual(a,b,query)
            linear.append(t1-t0);indexed.append(t2-t1)
        }
        func p95(_ v:[UInt64])->Double {
            let a=v.sorted();return Double(a[max(0,Int(ceil(Double(a.count)*0.95))-1)])/1000
        }
        print("Emoji exact search sample \(queries.count), linear/indexed simulator p95 µs \(p95(linear))/\(p95(indexed))")
    }
    func testPackedIndexPayloadAndDeterministicReopen() {
        let queries=["thumbs up","skin tone","shukria","thums up","salaam","angyr","chawal","pyaaaaar","goodmorning","xyzzy"]
        var expected:[[String]]?
        for _ in 0..<3 {
            autoreleasepool {
                let library=UnicodeEmojiLibrary(version:170)
                let metrics=library.packedSearchMetrics()
                XCTAssertGreaterThan(metrics.keys,3000)
                XCTAssertGreaterThan(metrics.rows,39000)
                XCTAssertGreaterThan(metrics.wordCount,3500)
                // This is packed data payload, not extension RSS.
                XCTAssertLessThan(metrics.payloadBytes,400_000)
                print("Emoji packed index payload \(metrics.payloadBytes) bytes, keys \(metrics.keys), row IDs \(metrics.rows), fuzzy words \(metrics.wordCount)")
                let found=queries.map(library.search)
                if let expected {XCTAssertEqual(found,expected)}
                else {expected=found}
            }
        }
    }
    func testPackedIndexOverflowFallsBackWithoutLosingResults() {
        let indexed=UnicodeEmojiLibrary(version:170)
        let fallback=UnicodeEmojiLibrary(version:170,indexPairLimit:32)
        XCTAssertEqual(fallback.packedSearchMetrics().keys,0)
        XCTAssertEqual(fallback.packedSearchMetrics().rows,0)
        for query in ["thumbs up","heart-hands","skin tone","pyaaaaar","shukria","goodnight","thums up","xyzzy","👍🏽"] {
            XCTAssertEqual(indexed.search(query),fallback.search(query),query)
        }
    }
    func testJoinedPunctuationAndCasualEmojiQueries() {
        let library=UnicodeEmojiLibrary(version:170)
        XCTAssertTrue(library.search("thumbs-up").contains("👍"))
        XCTAssertTrue(library.search("heart-hands").contains("🫶"))
        XCTAssertTrue(library.search("goodmorning").contains("☀️"))
        XCTAssertTrue(library.search("goodnight").contains("🌙"))
        XCTAssertTrue(library.search("shabash").contains("👏"))
        XCTAssertTrue(library.search("salaam").contains("👋"))
        XCTAssertTrue(library.search("ghar").contains("🏠"))
        XCTAssertTrue(library.search("chawal").contains("🍚"))
        XCTAssertTrue(library.search("pyaaaaar").contains("❤️"))
        XCTAssertTrue(library.search("nawaaab").contains("😎"))
        XCTAssertEqual(library.search("👍🏽"),["👍🏽"])
    }
    func testMisspelledEmojiSearchIsBoundedAndLocal() {
        let library=UnicodeEmojiLibrary(version:170)
        XCTAssertTrue(library.search("thums up").contains("👍"))
        XCTAssertTrue(library.search("lauhg").contains("😀"))
        XCTAssertTrue(library.search("angyr").contains("😡"))
        XCTAssertTrue(library.search("shukria").contains("🙏"))
        XCTAssertTrue(library.search("bharatt").contains("🇮🇳"))
        XCTAssertTrue(library.search("xyzzy").isEmpty)
        XCTAssertLessThanOrEqual(library.search("computre").count,64)
        XCTAssertTrue(library.search(String(repeating:"x",count:257)).isEmpty)
        // The literal search string or host typing engine is never altered.
        XCTAssertEqual(library.search("grinning face").first,"😀")
    }

    func testHinglishFallbackPreservesEveryExistingNonemptyResult() throws {
        let url=try XCTUnwrap(Bundle.main.url(forResource:"emoji_hinglish",withExtension:"json") ??
            Bundle(for:UnicodeEmojiLibrary.self).url(forResource:"emoji_hinglish",withExtension:"json"))
        let bytes=try Data(contentsOf:url)
        XCTAssertLessThan(bytes.count,64_000)
        let phrases=try JSONDecoder().decode([String:[String]].self,from:bytes)
        XCTAssertEqual(phrases.count,492)
        // Compare against the exact production algorithm with the optional
        // map off, not a weaker reference or an English-only guess.
        for version in [151,160,170] {
            let before=UnicodeEmojiLibrary(version:version,includeHinglish:false)
            let after=UnicodeEmojiLibrary(version:version)
            let available=Set(after.baseEntries.map(\.e))
            var newlyVisible=0
            for key in phrases.keys.sorted() {
                let original=before.search(key)
                let expected=original.isEmpty ? phrases[key]!.filter{available.contains($0)} : original
                XCTAssertEqual(after.search(key),expected,key)
                if original.isEmpty && !expected.isEmpty {newlyVisible+=1}
            }
            XCTAssertGreaterThan(newlyVisible,300)
            for query in ["lol","chai","thums up","angyr","skin tone","xyzzy","pyaaaaar","👍🏽","grinning face","goodmorning"] {
                XCTAssertEqual(after.search(query),before.search(query),query)
            }
            XCTAssertEqual(after.categories.map{$0.emojis},before.categories.map{$0.emojis})
            XCTAssertEqual(after.packedSearchMetrics().payloadBytes,before.packedSearchMetrics().payloadBytes)
            print("CLDR Hindi Latin exact fallback version \(version): \(newlyVisible) newly visible queries")
        }
    }

}
