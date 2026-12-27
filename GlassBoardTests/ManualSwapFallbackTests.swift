import XCTest
import UIKit
@testable import GlassBoard

@MainActor private final class ManualSwapDocument:NSObject,UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var documentContextBeforeInput:String?{text}
    var documentContextAfterInput:String?{""}
    var selectedText:String?{nil}
    var documentInputMode:UITextInputMode?{nil}
    var hasText:Bool{!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}
final class ManualSwapFallbackTests:XCTestCase {
    @MainActor func testSpareManualSwapSuggestionAndLiteralBoundary() async throws {
        let suite=UUID().uuidString, defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let p=LocalProfile(defaults)
        p.value.correct=true;p.value.learn=false;p.value.options.capitalize=false;p.value.options.mixed=false
        let doc=ManualSwapDocument(), board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func tap(_ id:String)throws {
            board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}));board.textDidChange(nil)
        }
        func raw(_ value:String)throws{
            doc.documentIdentifier=UUID();doc.text="the ";board.textDidChange(nil)
            for c in value{try tap("char_"+String(c))}
        }
        func waitFor(_ target:String) async throws{
            for _ in 0..<120{
                if board.testSuggestions.contains(where:{$0.word==target}){return}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            XCTFail("Expected manual target "+target)
        }
        for (typo,target) in [("exigenceis","exigencies"),("pubilcizer","publicizer"),("narctoise","narcotise")] {
            try raw(typo);try await waitFor(target)
            XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply})
            try tap("space");XCTAssertEqual(doc.text,"the "+typo+" ")
            try raw(typo);try await waitFor(target)
            let pick=try XCTUnwrap(board.testStrip.first{$0.currentTitle==target})
            pick.sendActions(for:.touchUpInside);XCTAssertEqual(doc.text,"the "+target+" ")
            XCTAssertNil(LocalProfile(defaults).value.approvedFixes?[typo])
        }
    }
}
