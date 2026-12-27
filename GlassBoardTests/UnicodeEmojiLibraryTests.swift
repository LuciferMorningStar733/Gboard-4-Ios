import XCTest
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

}
