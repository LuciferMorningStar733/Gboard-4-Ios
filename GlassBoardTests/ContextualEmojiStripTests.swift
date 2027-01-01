import XCTest
import UIKit
@testable import GlassBoard

@MainActor private final class EmojiStripDocument:NSObject,UITextDocumentProxy {
    let documentIdentifier=UUID()
    var text=""
    var selectedText:String?
    var isSecureTextEntry=false
    var documentContextBeforeInput:String?{text}
    var documentContextAfterInput:String?{""}
    var documentInputMode:UITextInputMode?{nil}
    var hasText:Bool{!text.isEmpty}
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}
final class ContextualEmojiStripTests:XCTestCase {
    @MainActor private func waitForGlyph(_ board:KeyboardViewController,_ glyph:String) async throws {
        for _ in 0..<30 {
            if board.testEmojiSuggestionGlyph==glyph{return}
            try await Task.sleep(nanoseconds:50_000_000)
        }
        XCTAssertEqual(board.testEmojiSuggestionGlyph,glyph)
    }
    @MainActor func testExplicitEmojiAppendKeepsThreeWordSlotsAndDoesNotAutoInsert() async throws {
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=EmojiStripDocument(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc
        board.testNeedsInputModeSwitchKey=false;board.testRequiresAppearance=true
        board.loadViewIfNeeded();board.viewWillAppear(false);board.viewDidAppear(false)
        defer{board.viewWillDisappear(false)}
        try await Task.sleep(nanoseconds:60_000_000)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func type(_ word:String)throws {
            for c in word{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}))}
        }
        try type("heart")
        try await waitForGlyph(board,"❤️")
        XCTAssertEqual(doc.text.lowercased(),"heart")
        XCTAssertEqual(board.testStrip.count,3)
        XCTAssertFalse(board.testSuggestions.contains{$0.word=="❤️"})
        let button=try XCTUnwrap(board.testEmojiSuggestionControl)
        // Hold the target, change the token, then release: old gesture must not append.
        button.sendActions(for:.touchDown);try type("s")
        button.sendActions(for:.touchUpInside)
        XCTAssertFalse(doc.text.contains("❤️"))
        doc.text="";board.selectionDidChange(nil);board.textDidChange(nil)
        try type("cool");try await waitForGlyph(board,"😎")
        let cool=try XCTUnwrap(board.testEmojiSuggestionControl)
        cool.sendActions(for:.touchDown);cool.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text.lowercased(),"cool 😎")
        cool.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text.lowercased(),"cool 😎")
    }
    @MainActor func testContextDisambiguationAndSensitiveScope() async throws {
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=EmojiStripDocument(),board=KeyboardViewController()
        doc.text="im "
        board.useTestDefaults(store);board.testProxy=doc;board.testNeedsInputModeSwitchKey=false
        board.testRequiresAppearance=true;board.loadViewIfNeeded();board.viewWillAppear(false);board.viewDidAppear(false)
        defer{board.viewWillDisappear(false)}
        try await Task.sleep(nanoseconds:60_000_000)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func typeSick()throws {
            for c in "sick"{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}))}
        }
        try typeSick();try await waitForGlyph(board,"🤒");XCTAssertEqual(doc.text.lowercased(),"im sick")
        doc.text="dude thats ";board.selectionDidChange(nil);board.textDidChange(nil)
        try typeSick();try await waitForGlyph(board,"🔥");XCTAssertEqual(doc.text.lowercased(),"dude thats sick")
        doc.isSecureTextEntry=true;board.selectionDidChange(nil)
        XCTAssertNil(board.testEmojiSuggestionGlyph)
        try await Task.sleep(nanoseconds:100_000_000)
        XCTAssertNil(board.testEmojiSuggestionGlyph)
    }
    @MainActor func testQueuedLettersAfterEmptySwipeRefreshOnlyFinalEmoji() async throws {
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=EmojiStripDocument(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc
        board.testNeedsInputModeSwitchKey=false;board.testRequiresAppearance=true
        board.loadViewIfNeeded();board.viewWillAppear(false);board.viewDidAppear(false)
        defer{board.viewWillDisappear(false)}
        board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        // Empty gesture takes the actual asynchronous decode/ordered drain path.
        // No main-actor yield between the swipe and released literals.
        board.canvasDidCommitSwipe(points:[],durationMs:100)
        for letter in "heart" {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(letter)}))
        }
        XCTAssertTrue(doc.text.isEmpty)
        XCTAssertNil(board.testEmojiSuggestionGlyph)
        try await waitForGlyph(board,"❤️")
        XCTAssertEqual(doc.text.lowercased(),"heart")
        XCTAssertEqual(board.testStrip.count,3)
        let button=try XCTUnwrap(board.testEmojiSuggestionControl)
        button.sendActions(for:.touchDown);button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text.lowercased(),"heart ❤️")
    }

}

extension ContextualEmojiStripTests {
    @MainActor func testEmojiPressNeverRecordsGlobeAndDisappearanceInvalidatesHeldOffer() async throws {
        let recorder=FlightRecorderRuntime.shared
        let enabledBefore=recorder.enabled
        recorder.setEnabled(false);recorder.setEnabled(true)
        defer{recorder.close();recorder.clear();recorder.setEnabled(enabledBefore)}
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=EmojiStripDocument(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc
        board.testNeedsInputModeSwitchKey=false;board.testRequiresAppearance=true
        board.loadViewIfNeeded();board.viewWillAppear(false);board.viewDidAppear(false)
        var presented=true
        defer{if presented{board.viewWillDisappear(false)}}
        try await Task.sleep(nanoseconds:60_000_000)
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for c in "heart"{board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="char_"+String(c)}))}
        try await waitForGlyph(board,"❤️")
        let button=try XCTUnwrap(board.testEmojiSuggestionControl)
        XCTAssertNil(board.testGlobeSwitchControl)
        XCTAssertFalse((button.actions(forTarget:board,forControlEvent:.touchDown) ?? []).contains("recordFlightGlobeContact:"))
        let slot=FlightRecorderAggregate.Event.switchRequest.rawValue
        let disappeared=FlightRecorderAggregate.Event.disappeared.rawValue
        let before=recorder.snapshot()
        button.sendActions(for:.touchDown)
        XCTAssertEqual(recorder.snapshot().events[slot],before.events[slot])
        board.viewWillDisappear(false);presented=false
        let after=recorder.snapshot()
        XCTAssertNil(board.testEmojiSuggestionGlyph)
        XCTAssertEqual(after.events[disappeared],before.events[disappeared]+1)
        button.sendActions(for:.touchUpInside)
        XCTAssertEqual(doc.text.lowercased(),"heart")
        XCTAssertEqual(recorder.snapshot().events[slot],before.events[slot])
    }
}
