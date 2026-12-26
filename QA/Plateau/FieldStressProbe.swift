import XCTest
import UIKit
import Darwin
@testable import GlassBoard

@MainActor private final class TraitProxy:NSObject,UITextDocumentProxy {
    var text=""
    var right=""
    var documentIdentifier=UUID()
    var selectedText:String?{nil}
    var keyboardType:UIKeyboardType = .default
    var isSecureTextEntry:Bool=false
    var textContentType:UITextContentType!
    var autocapitalizationType:UITextAutocapitalizationType = .none
    var returnKeyType:UIReturnKeyType = .default
    var contextLimit:Int?
    var reads=0
    var documentContextBeforeInput:String?{reads+=1;return contextLimit.map{String(text.suffix($0))} ?? text}
    var documentContextAfterInput:String?{right}
    var documentInputMode:UITextInputMode?{nil}
    var hasText:Bool{!text.isEmpty}
    func insertText(_ value:String){text+=value}
    func deleteBackward(){if !text.isEmpty{text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int) {}
    func setMarkedText(_ markedText:String,selectedRange:NSRange){}
    func unmarkText(){}
}
final class FieldStressProbe:XCTestCase {
    private let spec=LayoutSpec.loadBundled()
    private let pages:[KeyboardPage]=[.letters,.symbols,.symbols2]
    private func rss()->UInt64 {
        var info=mach_task_basic_info()
        var count=mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size/MemoryLayout<integer_t>.size)
        let cap=Int(count)
        let status=withUnsafeMutablePointer(to:&info){p in
            p.withMemoryRebound(to:integer_t.self,capacity:cap){
                task_info(mach_task_self_,task_flavor_t(MACH_TASK_BASIC_INFO),$0,&count)
            }
        }
        return status==KERN_SUCCESS ? UInt64(info.resident_size):0
    }
    @MainActor private func hit(_ key:KeySpec,board:KeyboardViewController,offset:[Double]=[0,0])throws {
        let canvas=board.testCanvas
        canvas.frame=CGRect(x:0,y:0,width:428,height:248)
        let f=key.rect(in:canvas.bounds)
        let point=CGPoint(x:f.midX+CGFloat(offset[0])*f.width,y:f.midY+CGFloat(offset[1])*f.height)
        let actual=try XCTUnwrap(canvas.keyAt(point:point),"field trait geometry")
        XCTAssertEqual(actual.id,key.id)
        canvas.deliver(actual,at:point);board.textDidChange(nil)
    }
    @MainActor private func page(_ target:KeyboardPage,board:KeyboardViewController)throws {
        let canvas=board.testCanvas
        if canvas.page==target{return}
        if target == .letters {
            try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id=="mode_letters"}),board:board)
        }else{
            if canvas.page == .letters {
                try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="mode_symbols"}),board:board)
            }
            if canvas.page != target{
                let id=target == .symbols2 ? "mode_symbols2":"mode_symbols"
                try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id==id}),board:board)
            }
        }
    }
    @MainActor private func type(_ text:String,board:KeyboardViewController,offsets:[[Double]]?=nil)throws {
        let canvas=board.testCanvas
        if let offsets {XCTAssertEqual(offsets.count,text.count)}
        for (i,c) in text.enumerated(){
            let value=String(c),offset=offsets?[i] ?? [0,0]
            if c.isASCII && c.isLetter{
                try page(.letters,board:board)
                if c.isUppercase{
                    if canvas.shiftState != 0 {canvas.shiftState=0}
                    try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="shift"}),board:board)
                }else if canvas.shiftState != 0 {canvas.shiftState=0}
                try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.label==value.lowercased()}),board:board,offset:offset)
            }else if let target=([canvas.page]+pages).first(where:{spec.keys(for:$0).contains{$0.label==value}}){
                try page(target,board:board)
                try hit(XCTUnwrap(spec.keys(for:target).first{$0.label==value}),board:board,offset:offset)
            }else{
                XCTFail("Unsupported fixture character: "+value)
            }
        }
    }

    private struct FieldCase {
        let id:String,trait:String,prefix:String,raw:String,expected:String
        let offsets:[[Double]]
        let autocorrect:Bool
        let resetBefore:Bool
    }
    private let fieldCases:[FieldCase]=[
        FieldCase(id:"F1", trait:"email", prefix:"", raw:"mesage.qa+test@example.org", expected:"mesage.qa+test@example.org", offsets:[[0.099,0.427],[-0.111,-0.103],[-0.195,0.084],[-0.112,0.2],[-0.055,-0.155],[-0.013,0.015],[0.187,0.049],[-0.082,-0.396],[0.051,-0.144],[-0.025,-0.141],[0.072,-0.181],[-0.102,-0.215],[-0.164,-0.164],[0.206,0.237],[-0.376,0.131],[-0.004,0.137],[-0.239,0.183],[0.142,0.052],[-0.021,0.213],[0.064,-0.184],[0.081,0.108],[-0.381,0.071],[0.036,-0.051],[-0.052,0.035],[0.146,-0.102],[-0.034,0.155]], autocorrect:false, resetBefore:false),
        FieldCase(id:"F2", trait:"url", prefix:"", raw:"https://example.org/reciept?ref=qa_094", expected:"https://example.org/reciept?ref=qa_094", offsets:[[-0.382,-0.072],[-0.135,-0.263],[-0.036,0.012],[-0.16,-0.152],[-0.125,0.11],[0.149,-0.175],[0.027,-0.095],[-0.106,-0.397],[0.064,-0.229],[-0.011,-0.082],[0.052,0.115],[-0.17,0.029],[0.147,0.103],[-0.129,0.166],[0.04,-0.391],[-0.015,0.102],[0.077,-0.003],[-0.016,0.089],[0.074,0.031],[0.047,0.168],[-0.054,-0.047],[0.116,0.428],[0.048,-0.032],[-0.035,0.015],[-0.045,-0.021],[0.073,-0.175],[0.068,0.084],[-0.17,0.105],[-0.048,-0.424],[-0.105,-0.065],[0.036,0.024],[-0.056,0.096],[-0.257,0.032],[-0.004,-0.062],[0.005,0.054],[-0.167,-0.395],[0.1,-0.007],[-0.076,0.086]], autocorrect:false, resetBefore:false),
        FieldCase(id:"F3", trait:"decimal", prefix:"", raw:"2380.75", expected:"2380.75", offsets:[[0.014,-0.405],[0.044,-0.206],[-0.072,0.212],[-0.053,0.046],[-0.158,0.244],[-0.116,-0.04],[0.073,0.028]], autocorrect:false, resetBefore:false),
        FieldCase(id:"F4", trait:"secure", prefix:"", raw:"qA9_demo!", expected:"qA9_demo!", offsets:[[0.003,0.401],[0.063,0.166],[-0.113,0.198],[0.043,-0.098],[0.047,0.254],[0.161,0.057],[0.031,0.019],[-0.009,-0.427],[-0.035,0.086]], autocorrect:false, resetBefore:false),
        FieldCase(id:"F5", trait:"ordinary", prefix:"", raw:"the mesage should be ready ", expected:"the message should be ready ", offsets:[[0.188,-0.409],[-0.013,-0.096],[-0.083,0.017],[-0.133,0.16],[-0.156,-0.179],[0.196,0.133],[0.161,0.205],[-0.006,0.377],[-0.022,-0.121],[0.053,-0.114],[-0.136,0.109],[-0.217,-0.065],[0.027,0.2],[0.047,0.017],[-0.045,-0.426],[0.167,0.001],[0.114,-0.217],[0.148,0.152],[-0.175,-0.137],[-0.233,0.016],[0.021,0.006],[0.165,-0.427],[-0.138,0.157],[0.189,-0.024],[-0.08,0.149],[-0.036,0.17],[-0.039,-0.02]], autocorrect:true, resetBefore:false),
        FieldCase(id:"F6", trait:"ordinary-reset", prefix:"", raw:"the setings are correct ", expected:"the settings are correct ", offsets:[[0.409,-0.196],[-0.22,-0.124],[0.093,-0.027],[0.169,-0.006],[0.011,0.146],[0.035,-0.041],[-0.095,-0.08],[-0.409,-0.175],[0.178,0.131],[-0.251,-0.013],[-0.073,0.178],[0.172,-0.186],[-0.009,0.037],[0.131,-0.007],[0.004,0.408],[0.056,-0.074],[0.216,0.07],[-0.091,-0.097],[0.056,0.215],[-0.188,0.031],[-0.205,0.128],[0.391,-0.066],[0.035,-0.044],[-0.089,-0.022]], autocorrect:true, resetBefore:true)
    ]
    @MainActor func testFieldTraitsAndNoCrossFieldReplacement() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let p=LocalProfile(defaults)
        p.value.correct=true;p.value.learn=false
        p.value.options.capitalize=false;p.value.options.period=false;p.value.options.adapt=false
        let board=KeyboardViewController(),first=TraitProxy()
        board.useTestDefaults(defaults);board.testProxy=first;board.loadViewIfNeeded();board.waitForTestEngine()
        var previous=[(TraitProxy,String)]()
        for row in fieldCases {
            let doc=TraitProxy()
            switch row.trait {
                case "email":doc.keyboardType = .emailAddress
                case "url":doc.keyboardType = .URL
                case "numeric":doc.keyboardType = .numberPad
                case "decimal":doc.keyboardType = .decimalPad
                case "secure":doc.isSecureTextEntry=true;doc.textContentType = .password
                case "otp":doc.textContentType = .oneTimeCode;doc.keyboardType = .numberPad
                default:doc.keyboardType = .default
            }
            doc.text=row.prefix
            board.testProxy=doc;board.textDidChange(nil)
            board.testCanvas.page = .letters;board.testCanvas.shiftState=0
            if row.resetBefore {
                doc.text="unrelated prefill";board.textDidChange(nil)
                doc.text=row.prefix;board.textDidChange(nil)
            }
            try type(row.raw,board:board,offsets:row.offsets)
            let exact=doc.text==row.prefix+row.expected
            print("SYNAPSE_FIELDS case=\(row.id) trait=\(row.trait) expectedAutocorrect=\(row.autocorrect) raw=\(row.raw) expected=\(row.expected) actual=\(String(doc.text.dropFirst(row.prefix.count))) exact=\(exact)")
            XCTAssertEqual(doc.text,row.prefix+row.expected,"trait "+row.trait)
            for (old,expected) in previous{XCTAssertEqual(old.text,expected,"cross-field mutation")}
            previous.append((doc,row.prefix+row.expected))
        }
        let secure=TraitProxy();secure.isSecureTextEntry=true;secure.textContentType = .password
        board.testProxy=secure;board.textDidChange(nil)
        try type("mesage ",board:board)
        XCTAssertEqual(secure.text,"mesage ","synthetic secure field boundary must remain literal")
        print("SYNAPSE_FIELDS synthetic secure separator retained; no claim of iOS system activation")
        // Pending a typo in ordinary text, switch field before the boundary:
        // new field must never inherit the old correction.
        let prose=TraitProxy();board.testProxy=prose;board.textDidChange(nil)
        try type("recieve",board:board)
        let email=TraitProxy();email.keyboardType = .emailAddress;email.text="stub"
        board.testProxy=email;board.textDidChange(nil)
        try type("@test.example",board:board)
        XCTAssertEqual(prose.text,"recieve")
        XCTAssertEqual(email.text,"stub@test.example")
        print("SYNAPSE_FIELDS cross-field partial typo preserved; no previous field mutation")
        XCTAssertTrue(LocalProfile(defaults).value.words.isEmpty,"Learning disabled")
    }
    @MainActor func testRapidSwitchingPressureAndContinuousInputRetention() async throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let p=LocalProfile(defaults)
        p.value.correct=false;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false
        p.value.options.adapt=false
        let board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testRequiresAppearance=true
        let initial=TraitProxy();board.testProxy=initial;board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:926);board.view.layoutIfNeeded()
        board.testMemoryHeadroom=64*1024*1024
        var all=[(TraitProxy,String)](),characters=0,pressure=0,detached=0,minRSS=UInt64.max,maxRSS:UInt64=0
        let start=ProcessInfo.processInfo.systemUptime,startRSS=rss()
        for n in 0..<48 {
            let doc=TraitProxy();doc.contextLimit=24
            doc.text="record \(n): "
            let expected=doc.text+"haan yaar item QA_067 16A ₹1,250 #B12 done lol "
            board.testProxy=doc
            board.viewWillAppear(false);board.viewDidAppear(false)
            for _ in 0..<25 {
                if board.testIdentity==doc.documentIdentifier {break}
                try await Task.sleep(nanoseconds:20_000_000)
            }
            XCTAssertEqual(board.testIdentity,doc.documentIdentifier)
            board.testCanvas.page = .letters;board.testCanvas.shiftState=0
            if n%6==0 {
                board.testMemoryHeadroom=4*1024*1024
                board.didReceiveMemoryWarning();pressure+=1
            }
            try type("haan yaar item QA_067 16A ₹1,250 #B12 done lol ",board:board)
            characters+="haan yaar item QA_067 16A ₹1,250 #B12 done lol ".count
            XCTAssertEqual(doc.text,expected,"literal retention before dismissal")
            all.append((doc,expected))
            if n%8==0 {
                let route=try "screen".map{c->CGPoint in
                    let k=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="char_"+String(c)})
                    return CGPoint(x:k.cx,y:k.cy)
                }
                board.canvasDidCommitSwipe(points:route,durationMs:300)
            }
            board.viewWillDisappear(false);board.viewDidDisappear(false)
            // Stale events after detach must be ignored, not sent to any doc.
            let k=try XCTUnwrap(spec.keys(for:.letters).first{$0.id=="char_x"})
            board.canvasDidTapKey(k);board.canvasDidRequestRepeatBackspace()
            detached+=2
            XCTAssertNil(board.testIdentity)
            XCTAssertEqual(doc.text,expected,"detached key must not mutate")
            board.testMemoryHeadroom=64*1024*1024
            let footprint=rss()
            if footprint>0{minRSS=min(minRSS,footprint);maxRSS=max(maxRSS,footprint)}
        }
        try await Task.sleep(nanoseconds:100_000_000)
        for (doc,expected) in all{XCTAssertEqual(doc.text,expected,"late task mutated previous field")}
        XCTAssertTrue(board.testSuggestions.isEmpty)
        print("SYNAPSE_FIELDS_LIFECYCLE fields=\(all.count) literal_chars=\(characters) pressure_events=\(pressure) detached_events=\(detached) elapsed=\(ProcessInfo.processInfo.systemUptime-start) rssStart=\(startRSS) rssMin=\(minRSS) rssMax=\(maxRSS) rssEnd=\(rss()) exact=true")
    }
}

@MainActor private final class WeakTraitProxy {
    weak var value:TraitProxy?
    init(_ value:TraitProxy){self.value=value}
}

extension FieldStressProbe {
    @MainActor func testReleasedDocumentMemoryPlateau() async throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let p=LocalProfile(defaults)
        p.value.correct=false;p.value.learn=false;p.value.options.capitalize=false;p.value.options.period=false
        p.value.options.adapt=false
        let board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testRequiresAppearance=true
        let initial=TraitProxy();board.testProxy=initial;board.loadViewIfNeeded()
        board.view.frame=CGRect(x:0,y:0,width:428,height:926);board.view.layoutIfNeeded()
        board.testMemoryHeadroom=64*1024*1024
        let startRSS=rss()
        var retained=0
        for batch in 0..<3 {
            var refs=[WeakTraitProxy](),maxRSS=rss()
            let before=rss()
            for n in 0..<48 {
                let doc=TraitProxy();doc.contextLimit=24
                refs.append(WeakTraitProxy(doc))
                doc.text="batch \(batch) record \(n): "
                let raw="haan yaar item QA_067 16A ₹1,250 #B12 done lol "
                let expected=doc.text+raw
                board.testProxy=doc
                board.viewWillAppear(false);board.viewDidAppear(false)
                for _ in 0..<25{
                    if board.testIdentity==doc.documentIdentifier{break}
                    try await Task.sleep(nanoseconds:20_000_000)
                }
                XCTAssertEqual(board.testIdentity,doc.documentIdentifier)
                board.testCanvas.page = .letters;board.testCanvas.shiftState=0
                if n%6==0{board.testMemoryHeadroom=4*1024*1024;board.didReceiveMemoryWarning()}
                try type(raw,board:board)
                XCTAssertEqual(doc.text,expected)
                board.viewWillDisappear(false);board.viewDidDisappear(false)
                XCTAssertNil(board.testIdentity)
                XCTAssertEqual(doc.text,expected)
                board.testProxy=nil
                board.testMemoryHeadroom=64*1024*1024
                maxRSS=max(maxRSS,rss())
            }
            let end=rss()
            // Release all per-field mock proxies and allow cancelled tasks and
            // autoreleased UIKit objects to settle before the next batch.
            try await Task.sleep(nanoseconds:500_000_000)
            let quiescent=rss(),alive=refs.filter{$0.value != nil}.count
            retained+=alive
            XCTAssertEqual(alive,0,"dismissed mock document retained")
            print("SYNAPSE_PLATEAU batch=\(batch) fields=48 startRSS=\(before) peakRSS=\(maxRSS) endRSS=\(end) quiescentRSS=\(quiescent) liveMockDocs=\(alive)")
        }
        XCTAssertEqual(retained,0)
        print("SYNAPSE_PLATEAU total fields=144 literal_chars=6768 rssStart=\(startRSS) rssEnd=\(rss()) liveMockDocs=\(retained)")
    }
}
