import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class GlobeTestDocument:NSObject,UITextDocumentProxy {
    let documentIdentifier=UUID()
    var text=""
    var selectedText:String?
    var documentContextBeforeInput:String? {text}
    var documentContextAfterInput:String? {""}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {!text.isEmpty}
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}

final class GlobeSwitchPolicyTests:XCTestCase {
    @MainActor private func switches(_ root:UIView)->[UIButton] {
        let own=(root as? UIButton).flatMap{b in
            b.accessibilityLabel=="Switch keyboard for system dictation" ? b:nil
        }.map{[$0]} ?? []
        return own+root.subviews.flatMap{switches($0)}
    }
    @MainActor func testSystemProvidedGlobeDoesNotDuplicateSwitchTarget() throws {
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=GlobeTestDocument()
        board.useTestDefaults(store);board.testProxy=doc
        board.testNeedsInputModeSwitchKey=false;board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:300)
        board.view.setNeedsLayout();board.view.layoutIfNeeded()
        XCTAssertTrue(switches(board.view).isEmpty)
        XCTAssertNil(board.testGlobeSwitchControl)
        let letter=try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.id=="char_a"})
        board.canvasDidTapKey(letter)
        XCTAssertTrue(switches(board.view).isEmpty)
        XCTAssertFalse(doc.text.isEmpty)
    }
    @MainActor func testRequiredSwitchControlIsBoundedAndRebuildsWhenSystemChanges() throws {
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=GlobeTestDocument()
        board.useTestDefaults(store);board.testProxy=doc
        board.testNeedsInputModeSwitchKey=true;board.loadViewIfNeeded()
        for width:CGFloat in [320,428,768] {
            board.view.frame=CGRect(x:0,y:0,width:width,height:300)
            board.view.setNeedsLayout();board.view.layoutIfNeeded()
            let globe=try XCTUnwrap(board.testGlobeSwitchControl)
            XCTAssertEqual(switches(board.view).count,1)
            XCTAssertGreaterThan(globe.bounds.width,0)
            XCTAssertLessThanOrEqual(globe.bounds.width,44.05)
            XCTAssertTrue(globe.allControlEvents.contains(.touchUpInside))
            XCTAssertTrue(globe.allControlEvents.contains(.touchDown))
            let center=globe.convert(CGPoint(x:globe.bounds.midX,y:globe.bounds.midY),to:board.view)
            XCTAssertTrue(board.view.hitTest(center,with:nil) === globe || board.view.hitTest(center,with:nil)?.isDescendant(of:globe)==true)
        }
        board.testNeedsInputModeSwitchKey=false
        board.viewWillLayoutSubviews();board.view.layoutIfNeeded()
        XCTAssertNil(board.testGlobeSwitchControl);XCTAssertTrue(switches(board.view).isEmpty)
        board.testNeedsInputModeSwitchKey=true
        board.viewWillLayoutSubviews();board.view.layoutIfNeeded()
        XCTAssertNotNil(board.testGlobeSwitchControl);XCTAssertEqual(switches(board.view).count,1)
        XCTAssertTrue(doc.text.isEmpty)
    }
}
