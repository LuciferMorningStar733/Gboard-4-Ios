import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class LearningProbeProxy:NSObject,UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var selectedText:String? {nil}
    var documentContextBeforeInput:String? {text}
    var documentContextAfterInput:String? {""}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}

final class LearningProbe:XCTestCase {
    @MainActor func testExplicitSyntheticPersonalisationAndUndo() async throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        func make(_ defaults:UserDefaults)->(KeyboardViewController,LearningProbeProxy) {
            let p=LocalProfile(defaults)
            p.value.correct=true;p.value.learn=true;p.value.options.capitalize=false;p.value.options.period=false
            let board=KeyboardViewController(),doc=LearningProbeProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            return (board,doc)
        }
        func type(_ word:String,board:KeyboardViewController)throws {
            for ch in word {
                let id=ch==" " ? "space":"char_"+String(ch)
                board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id==id}))
                board.textDidChange(nil)
            }
        }
        func reset(_ board:KeyboardViewController,_ doc:LearningProbeProxy,_ text:String="") {
            doc.documentIdentifier=UUID();doc.text=text;board.textDidChange(nil)
        }
        for (personal,typo) in [("quorvix","quorvux"),("malnora","malmora")] {
            let coldSuite=UUID().uuidString,learnSuite=UUID().uuidString
            let cold=try XCTUnwrap(UserDefaults(suiteName:coldSuite)),learn=try XCTUnwrap(UserDefaults(suiteName:learnSuite))
            defer{cold.removePersistentDomain(forName:coldSuite);learn.removePersistentDomain(forName:learnSuite)}
            let (coldBoard,coldDoc)=make(cold)
            try type(typo+" ",board:coldBoard)
            print("SYNAPSE_LEARNING cold raw=\(typo) actual=\(coldDoc.text)")
            let (board,doc)=make(learn)
            for i in 0..<3 {
                reset(board,doc,"try ")
                try type(personal,board:board)
                // Explicit literal choice is the intentional teach signal;
                // no blind autocorrect/unsupported implicit inference.
                board.waitForTestEngine()
                await Task.yield()
                let literal=try XCTUnwrap(board.testStrip.first{$0.currentTitle==personal},
                                           "Raw literal must remain available for explicit acceptance")
                literal.sendActions(for:.touchUpInside)
                XCTAssertEqual(doc.text,"try "+personal+" ")
                print("SYNAPSE_LEARNING accepted \(personal) iteration=\(i+1)")
            }
            let learned=LocalProfile(learn).value.words[personal] ?? 0
            XCTAssertGreaterThanOrEqual(learned,3)
            // Cold controller instance with only the persisted profile.
            let (restored,restoredDoc)=make(learn)
            try type(String(personal.prefix(4)),board:restored)
            restored.waitForTestEngine()
            for _ in 0..<30 {
                if restored.testSuggestions.contains(where:{$0.word==personal}){break}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            let prefix=restored.testSuggestions.map{$0.word}
            print("SYNAPSE_LEARNING restored words=\(learned) personal=\(personal) prefix candidates=\(prefix)")
            reset(restored,restoredDoc)
            try type(typo,board:restored)
            restored.waitForTestEngine();await Task.yield()
            let offered=restored.testSuggestions.map{$0.word}
            try type(" ",board:restored)
            print("SYNAPSE_LEARNING learned raw=\(typo) before-boundary=\(offered) actual=\(restoredDoc.text)")
            // Ask for the existing, stronger two-explicit-choices behavior.
            // Never infer this mapping merely from three literal accepts.
            XCTAssertNil(LocalProfile(learn).value.approvedFixes?[typo])
            for i in 0..<2 {
                reset(restored,restoredDoc)
                try type(typo,board:restored)
                restored.waitForTestEngine()
                for _ in 0..<40 {
                    if restored.testStrip.contains(where:{$0.currentTitle==personal}){break}
                    try await Task.sleep(nanoseconds:5_000_000)
                }
                let intended=try XCTUnwrap(restored.testStrip.first{$0.currentTitle==personal})
                intended.sendActions(for:.touchUpInside)
                XCTAssertEqual(restoredDoc.text,personal+" ")
                let p=LocalProfile(learn).value
                print("SYNAPSE_LEARNING explicit-typo-choice \(i+1) raw=\(typo) pending=\(p.pendingChoices?[typo] ?? "<none>") approved=\(p.approvedFixes?[typo] ?? "<none>")")
            }
            let approval=LocalProfile(learn).value.approvedFixes?[typo]
            XCTAssertEqual(approval,personal,"Two deliberate identical corrections should persist an exact mapping")
            let (confirmed,confirmedDoc)=make(learn)
            try type(typo+" ",board:confirmed)
            XCTAssertEqual(confirmedDoc.text,personal+" ")
            let delete=try XCTUnwrap(keys.first{$0.id=="backspace"})
            confirmed.canvasDidTapKey(delete);confirmed.textDidChange(nil)
            XCTAssertEqual(confirmedDoc.text,typo+" ")
            XCTAssertEqual(LocalProfile(learn).value.rejected[typo],personal)
            reset(confirmed,confirmedDoc)
            try type(typo+" ",board:confirmed)
            XCTAssertEqual(confirmedDoc.text,typo+" ")
            print("SYNAPSE_LEARNING explicit-correction persisted and undo/rejection respected raw=\(typo)")
        }
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let (board,doc)=make(defaults)
        try type("recieve ",board:board)
        XCTAssertEqual(doc.text,"receive ")
        let back=try XCTUnwrap(keys.first{$0.id=="backspace"})
        board.canvasDidTapKey(back);board.textDidChange(nil)
        XCTAssertEqual(doc.text,"recieve ")
        print("SYNAPSE_LEARNING undo rejection=\(LocalProfile(defaults).value.rejected["recieve"] ?? "<none>") actual=\(doc.text)")
    }
}
