import XCTest
import UIKit
import QuartzCore
@testable import GlassBoard

@MainActor private final class FlightDocument:NSObject,UITextDocumentProxy {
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
final class FlightRecorderScopeTests:XCTestCase {
    @MainActor func testOrdinaryContactsRecordedButSecureAndDisabledAreNot() async throws {
        let recorder=FlightRecorderRuntime.shared
        let previous=recorder.enabled
        recorder.setEnabled(true);recorder.clear()
        defer{recorder.close();recorder.clear();recorder.setEnabled(previous)}
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=FlightDocument(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc;board.testRequiresAppearance=true
        board.loadViewIfNeeded();board.view.frame=CGRect(x:0,y:0,width:428,height:300)
        board.viewWillAppear(false);board.viewDidAppear(false)
        defer{board.viewWillDisappear(false)}
        try await Task.sleep(nanoseconds:60_000_000)
        let canvas=board.testCanvas
        func tap(_ id:String) throws {
            let owner=NSObject()
            let k=try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.id==id})
            let rect=k.rect(in:canvas.bounds)
            canvas.simulateContactDown(ObjectIdentifier(owner),key:k,at:CGPoint(x:rect.midX,y:rect.midY),timestamp:CACurrentMediaTime())
            canvas.simulateContactUp(ObjectIdentifier(owner))
        }
        try tap("char_a")
        let first=recorder.snapshot()
        XCTAssertGreaterThan(first.events[FlightRecorderAggregate.Event.contact.rawValue],0)
        XCTAssertGreaterThan(first.events[FlightRecorderAggregate.Event.delivered.rawValue],0)
        XCTAssertGreaterThan(first.timing[FlightRecorderAggregate.Stage.proxyInsert.rawValue].count,0)
        XCTAssertFalse(doc.text.isEmpty)
        doc.isSecureTextEntry=true
        board.selectionDidChange(nil)
        try tap("char_b")
        let second=recorder.snapshot()
        XCTAssertEqual(second.events[FlightRecorderAggregate.Event.contact.rawValue],first.events[FlightRecorderAggregate.Event.contact.rawValue])
        XCTAssertEqual(second.events[FlightRecorderAggregate.Event.delivered.rawValue],first.events[FlightRecorderAggregate.Event.delivered.rawValue])
        XCTAssertEqual(second.timing[FlightRecorderAggregate.Stage.proxyInsert.rawValue].count,first.timing[FlightRecorderAggregate.Stage.proxyInsert.rawValue].count)
        recorder.setEnabled(false)
        doc.isSecureTextEntry=false
        board.selectionDidChange(nil)
        try tap("char_c")
        XCTAssertEqual(recorder.snapshot().events[FlightRecorderAggregate.Event.contact.rawValue],0)
        XCTAssertNil(recorder.export())
    }
}

extension FlightRecorderScopeTests {
    @MainActor func testGlobeBreadcrumbRequiresLiveOrdinaryScopeWithoutCallingSystemPicker() async throws {
        let recorder=FlightRecorderRuntime.shared
        let enabledBefore=recorder.enabled
        recorder.setEnabled(false);recorder.setEnabled(true)
        defer{recorder.close();recorder.clear();recorder.setEnabled(enabledBefore)}
        let suite=UUID().uuidString,store=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{store.removePersistentDomain(forName:suite)}
        let doc=FlightDocument(),board=KeyboardViewController()
        board.useTestDefaults(store);board.testProxy=doc
        board.testRequiresAppearance=true;board.testNeedsInputModeSwitchKey=true
        board.loadViewIfNeeded();board.view.frame=CGRect(x:0,y:0,width:428,height:300)
        board.viewWillAppear(false);board.viewDidAppear(false)
        var presented=true
        defer{if presented{board.viewWillDisappear(false)}}
        try await Task.sleep(nanoseconds:60_000_000)
        board.viewWillLayoutSubviews();board.view.layoutIfNeeded()
        let globe=try XCTUnwrap(board.testGlobeSwitchControl)
        XCTAssertNil(board.testEmojiSuggestionControl)
        XCTAssertTrue((globe.actions(forTarget:board,forControlEvent:.touchDown) ?? []).contains("recordFlightGlobeContact:"))
        XCTAssertTrue(globe.allControlEvents.contains(.touchUpInside))
        let slot=FlightRecorderAggregate.Event.switchRequest.rawValue
        let before=recorder.snapshot().events[slot]
        board.testRecordFlightGlobeContact(globe)
        XCTAssertEqual(recorder.snapshot().events[slot],before+1)
        // Host silently changed the field; do not depend on a selection callback.
        doc.isSecureTextEntry=true
        board.testRecordFlightGlobeContact(globe)
        XCTAssertEqual(recorder.snapshot().events[slot],before+1)
        doc.isSecureTextEntry=false
        board.testNeedsInputModeSwitchKey=false
        board.viewWillLayoutSubviews();board.view.layoutIfNeeded()
        XCTAssertNil(board.testGlobeSwitchControl)
        board.testRecordFlightGlobeContact(globe) // previously retained, detached control
        XCTAssertEqual(recorder.snapshot().events[slot],before+1)
        board.viewWillDisappear(false);presented=false
        board.testRecordFlightGlobeContact(globe)
        XCTAssertEqual(recorder.snapshot().events[slot],before+1)
        XCTAssertTrue(doc.text.isEmpty)
    }
}
