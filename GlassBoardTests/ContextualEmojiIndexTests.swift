import XCTest
@testable import GlassBoard

final class ContextualEmojiIndexTests:XCTestCase {
    func testDictionaryAndContextualSenses() throws {
        let index=try XCTUnwrap(ContextualEmojiIndex.load())
        func first(_ s:String)->String? { index.suggest(before:s,version:151).first?.glyph }
        XCTAssertEqual(first("heart"),"❤️")
        XCTAssertEqual(first("cool"),"😎")
        XCTAssertEqual(first("HEART"),"❤️")
        XCTAssertEqual(first("I'm sick"),"🤒")
        XCTAssertEqual(first("dude thats sick"),"🔥")
        XCTAssertEqual(first("I got a cold"),"🤧")
        XCTAssertEqual(first("outside is cold"),"🥶")
        XCTAssertEqual(first("the curry is hot"),"🌶️")
        XCTAssertEqual(first("the summer is hot"),"🥵")
        XCTAssertEqual(first("bro that song is fire"),"🔥")
        XCTAssertEqual(first("lol im dead"),"💀")
        XCTAssertEqual(first("that feature is killer"),"🔥")
        XCTAssertEqual(first("it was funny im crying"),"😂")
        XCTAssertEqual(first("im sad and crying"),"😢")
        XCTAssertEqual(first("good night"),"🌙")
        for query in ["happy","birthday","chai","cricket","india","bicycle","cat","pizza","computer","airplane","snowflake"] {
            XCTAssertFalse(index.lookup(query,version:151).isEmpty,query)
        }
        for s in ["sic","qwerty","sick","im not sick","sick of this","killer","curl /heart","me@heart","heart:","123 heart"] {
            XCTAssertTrue(index.suggest(before:s,version:151).isEmpty,s)
        }
    }

    func testInvalidDataFailsClosed() {
        XCTAssertNil(ContextualEmojiIndex(data:Data()))
        XCTAssertNil(ContextualEmojiIndex(data:Data(repeating:255,count:27)))
        XCTAssertNil(ContextualEmojiIndex(data:Data(repeating:0,count:300_001)))
    }
}
