import XCTest
import UIKit
import Darwin
@testable import GlassBoard

@MainActor private final class Hard13StartupProxy:NSObject,UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var selectedText:String?{nil}
    var documentContextBeforeInput:String?{text}
    var documentContextAfterInput:String?{""}
    var documentInputMode:UITextInputMode?{nil}
    var hasText:Bool{!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int){}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}
final class AHard13StartupProbe:XCTestCase {
    private func residentBytes()->UInt64 {
        var info=mach_task_basic_info()
        var count=mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size/MemoryLayout<integer_t>.size)
        let cap=Int(count)
        let status=withUnsafeMutablePointer(to:&info) { p in
            p.withMemoryRebound(to:integer_t.self,capacity:cap) {
                task_info(mach_task_self_,task_flavor_t(MACH_TASK_BASIC_INFO),$0,&count)
            }
        }
        return status==KERN_SUCCESS ? UInt64(info.resident_size):0
    }
    @MainActor func testFreshControllerLoadAndColdLiteral() throws {
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        for (n,word) in ["acknowledgement","internationalisation","haematopoietic","professionalisation","callisthenics","anaemia"].enumerated() {
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=true;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            let beforeRSS=residentBytes(),start=ProcessInfo.processInfo.systemUptime
            let doc=Hard13StartupProxy(),board=KeyboardViewController()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
            let viewReady=ProcessInfo.processInfo.systemUptime
            // No explicit engine wait before immediate key entry: this
            // exercises startup/cold-or-busy use, not forced resource failure.
            let canvas=board.testCanvas
            for c in word+" " {
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let id=c==" " ? "space":"char_"+String(c)
                let k=try XCTUnwrap(keys.first{$0.id==id})
                let pt=CGPoint(x:k.cx*canvas.bounds.width,y:k.cy*canvas.bounds.height)
                canvas.deliver(try XCTUnwrap(canvas.keyAt(point:pt)),at:pt)
                board.textDidChange(nil)
            }
            let raw=doc.text
            board.waitForTestEngine()
            let ready=ProcessInfo.processInfo.systemUptime,afterRSS=residentBytes()
            let preserved=raw==word+" "
            print("SYNAPSE_HARD13_STARTUP word=\(word) sample=\(n) freshViewMS=\((viewReady-start)*1000) viewAndPrewaitTypingPlusReadyMS=\((ready-start)*1000) rssBefore=\(beforeRSS) rssAfter=\(afterRSS) coldOrBusyLiteral=\(preserved)")
        }
    }
}
