import XCTest
import UIKit
@testable import GlassBoard

@MainActor private final class ColdRankedDocument: NSObject, UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var documentContextBeforeInput:String? {text}
    var documentContextAfterInput:String? {""}
    var selectedText:String? {nil}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    func insertText(_ value:String) {text+=value}
    func deleteBackward() {if !text.isEmpty {text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int) {}
    func setMarkedText(_ markedText:String, selectedRange:NSRange) {}
    func unmarkText() {}
}

final class ColdRankedFallbackTests: XCTestCase {
    @MainActor func testColdFallbackProtectsRankedMotorCollisionLiterals() throws {
        let suite=UUID().uuidString, defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {defaults.removePersistentDomain(forName:suite)}
        let profile=LocalProfile(defaults)
        profile.value.correct=true
        profile.value.learn=false
        profile.value.options.capitalize=false
        profile.value.options.mixed=true
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        let doc=ColdRankedDocument(), board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let canvas=board.testCanvas
        func tap(_ label:String)throws {
            canvas.frame=CGRect(x:0,y:0,width:428,height:248)
            let key=try XCTUnwrap(keys.first{$0.id==label})
            let frame=key.rect(in:canvas.bounds)
            let point=CGPoint(x:frame.midX+0.18*frame.width,y:frame.midY-0.16*frame.height)
            canvas.deliver(try XCTUnwrap(canvas.keyAt(point:point)),at:point,contactMs:22)
            board.textDidChange(nil)
        }
        func type(_ raw:String, prefix:String, expected:String)throws {
            doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
            for c in raw {try tap("char_"+String(c))}
            try tap("space")
            XCTAssertEqual(doc.text,prefix+expected+" ",raw)
        }
        let literalRows=[("cpu ","amd"),("apk ","abd"),("a ","thunk"),("cohort ","nad"),("please run ","bunx"),("we checked ","dkms"),("the new ","openapi"),("kal ","milta"),("bhai ","dekhlo"),("the ","opencl"),("the ","wgsl"),("the ","shader"),("lol ","mogger"),("the ","oesophageal"),("the ","oedematous"),("the ","hematomas"),("the ","rasterisation"),("bro ","npcs"),("bhai ","deccani"),("ghar ki ","tameer"),("bro ","povs"),("kya ","fikr"),("miyan ","biryaani"),("arey ","arree"),("run ","rustc"),("run ","systemd"),("run ","systemctl"),("check ","journalctl"),("run ","rustfmt")]
        // Rapid callbacks without awaiting the engine: the pre-existing
        // cold Swift shortcut must never trample a ranked literal.
        for (prefix,raw) in literalRows {try type(raw,prefix:prefix,expected:raw)}
        board.waitForTestEngine()
        for (prefix,raw) in literalRows {try type(raw,prefix:prefix,expected:raw)}
        // At these exact off-centre contacts Beta27 already offered
        // "the" manually without auto-committing thw. Preserve that
        // ambiguity rather than weaken the short-token confidence gate.
        try type("thw",prefix:"please ",expected:"thw")
        // Genuine corrections remain required at the same contacts.
        for (raw,target) in [("mesage","message"),("rihht","right"),("teh","the")] {
            try type(raw,prefix:"please ",expected:target)
        }
    }
}
