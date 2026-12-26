import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class AmbiguityProxy: NSObject, UITextDocumentProxy {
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
final class AmbiguityHoldout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the annual ","budjet","budget",true),
        ("please ","confrm","confirm",true),
        ("the final ","aproval","approval",true),
        ("a smooth ","transiton","transition",true),
        ("an urgent ","notifcation","notification",true),
        ("the train ","deparure","departure",true),
        ("the current ","situaton","situation",true),
        ("the invoice ","refrence","reference",true),
        ("a necessary ","precautionn","precaution",true),
        ("a reliable ","conection","connection",true),
        ("an unexpected ","interuption","interruption",true),
        ("some useful ","informtion","information",true),
        ("the weekly ","sumary","summary",true),
        ("the correct ","adresss","address",true),
        ("the exact ","dimentions","dimensions",true),
        ("the printed ","intructions","instructions",true),
        ("please ","recomend","recommend",true),
        ("the delivery ","estimete","estimate",true),
        ("the event ","schedul","schedule",true),
        ("the room ","ventlation","ventilation",true),
        ("a permanent ","soluton","solution",true),
        ("the electric ","insulaton","insulation",true),
        ("the final ","inspecion","inspection",true),
        ("the official ","documnt","document",true),
        ("the new ","subscrption","subscription",true),
        ("our monthly ","expendture","expenditure",true),
        ("the local ","distribtor","distributor",true),
        ("the package ","contnts","contents",true),
        ("an actual ","observaton","observation",true),
        ("the file ","permssion","permission",true),
        ("it was ","stiled","stiled",false),
        ("we saw ","platedd","platedd",false),
        ("a certain ","praced","praced",false),
        ("the old ","caft","caft",false),
        ("the new ","caterg","caterg",false),
        ("it looks ","shaterd","shaterd",false),
        ("a small ","drame","drame",false),
        ("we need ","moter","moter",false),
        ("the usual ","collar","collar",false),
        ("a local ","vender","vender",false),
        ("they found ","clasped","clasped",false),
        ("the report ","clary","clary",false),
        ("the old ","famly","famly",false),
        ("the next ","reson","reson",false),
        ("the tools ","polsh","polsh",false),
        ("the final ","vased","vased",false),
        ("the ","aeration","aeration",true),
        ("the ","cogency","cogency",true),
        ("a ","parapet","parapet",true),
        ("the ","tessellation","tessellation",true),
        ("the ","inflection","inflection",true),
        ("the ","haemoglobin","haemoglobin",true),
        ("the ","carburettor","carburettor",true),
        ("the ","jewellery","jewellery",true),
        ("the ","manoeuvring","manoeuvring",true),
        ("the ","enrolment","enrolment",true),
        ("the ","favourable","favourable",true),
        ("the ","estoppel","estoppel",true),
        ("an ","anastomosis","anastomosis",true),
        ("the ","cholecystitis","cholecystitis",true),
        ("a ","sphygmometer","sphygmometer",true),
        ("the ","serpentine","serpentine",true),
        ("a ","photodiode","photodiode",true),
        ("the ","potentiometer","potentiometer",true),
        ("the ","oscillogram","oscillogram",true),
        ("the ","crystallography","crystallography",true),
        ("the ","lithography","lithography",true),
        ("an ","eigenvector","eigenvector",true),
        ("a ","bijection","bijection",true),
        ("a ","mutex","mutex",true),
        ("the ","protobuf","protobuf",true),
        ("the ","webhook","webhook",true),
        ("the ","bitmask","bitmask",true),
        ("the ","telemetry","telemetry",true),
        ("team ","norvellan","norvellan",true),
        ("client ","veldrick","veldrick",true),
        ("please ","bhoolna","bhoolna",true),
        ("haan ","bilkul","bilkul",true),
        ("kal ","milenge","milenge",true),
        ("abhi ","rukna","rukna",true),
        ("yaar ","sunn","sunn",true),
        ("bro ","ngl","ngl",true),
        ("lol ","bruh","bruh",true),
        ("the ","tbh","tbh",true),
        ("please ","idk","idk",true),
        ("the ","qa_067","qa_067",true),
        ("use ","rfc_9325","rfc_9325",true),
        ("the ","16a","16a",true),
        ("the ","3bhk","3bhk",true),
        ("the ","x86","x86",true),
        ("the ","v9alpha","v9alpha",true),
        ("the ","r2d2","r2d2",true),
        ("the ","s3","s3",true),
        ("the ","mcb","mcb",true),
        ("the ","pd65","pd65",true),
        ("the ","i2c","i2c",true)
    ]
    @MainActor func testUnseenLiteralAndCorrections() throws {
        let spec=LayoutSpec.loadBundled()
        let pages:[KeyboardPage]=[.letters,.symbols,.symbols2]
        for mode in [1,2] {
            // New isolated profile, personalization and autocapitalization
            // disabled for apples-to-apples scoring. No learning across rows.
            let suite=UUID().uuidString
            let defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=(mode != 0)
            profile.value.learn=false
            profile.value.options.capitalize=false
            profile.value.options.period=false
            // Enable explicitly supported optional alternate for >; report
            // that this is not part of the default primary symbol page.
            profile.value.options.alternate=true
            let board=KeyboardViewController(),doc=AmbiguityProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            var seed:UInt64=2609018
            func jitter()->CGFloat { seed = seed &* 6364136223846793005 &+ 1;return CGFloat((seed >> 33) % 10001)/10000 * 0.84 - 0.42 }
            func hit(_ k:KeySpec)throws {
                if mode==1 {board.canvasDidTapKey(k)}
                else {
                    canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                    let pt=CGPoint(x:(k.cx+jitter()*k.w)*canvas.bounds.width,y:(k.cy+jitter()*k.h)*canvas.bounds.height)
                    let resolved=try XCTUnwrap(canvas.keyAt(point:pt))
                    XCTAssertEqual(resolved.id,k.id)
                    canvas.deliver(resolved,at:pt)
                }
                board.textDidChange(nil)
            }
            func page(_ target:KeyboardPage)throws {
                if canvas.page==target{return}
                if target == .letters {try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id=="mode_letters"}))}
                else {
                    if canvas.page == .letters {try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="mode_symbols"}))}
                    if canvas.page != target {
                        let id=target == .symbols2 ? "mode_symbols2":"mode_symbols"
                        try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id==id}))
                    }
                }
            }
            func type(_ ch:Character)throws {
                let value=String(ch)
                if ch.isASCII && ch.isLetter {
                    try page(.letters)
                    if ch.isUppercase {
                        if canvas.shiftState != 0{canvas.shiftState=0}
                        try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="shift"}))
                    } else if canvas.shiftState != 0{canvas.shiftState=0}
                    try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.label==value.lowercased()}))
                    return
                }
                if let target=([canvas.page]+pages).first(where:{spec.keys(for:$0).contains{$0.label==value}}) {
                    try page(target);try hit(XCTUnwrap(spec.keys(for:target).first{$0.label==value}));return
                }
                // Verified long-press symbol option, never invent an unmapped
                // smart quote or insert text through the host directly.
                if let alternate=Options.symbols.first(where:{$0.value==value}) {
                    try page(.letters)
                    let key=try XCTUnwrap(spec.keys(for:.letters).first{$0.label==alternate.key})
                    board.canvasDidLongPressKey(key,accent:value);board.textDidChange(nil)
                    return
                }
                XCTFail("Unavailable symbol "+value)
            }
            func reset(_ prefix:String) {
                doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
                canvas.page = .letters;canvas.shiftState=0
            }
            if mode==0 {
                var supported=0,pass=0,unsupported=0
                for (i,phrase) in literals.enumerated(){
                    let missing=phrase.filter{ c in
                        let label=String(c)
                        return !(c.isASCII&&c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==label}}) && !Options.symbols.values.contains(label)
                    }
                    if !missing.isEmpty {
                        print("SYNAPSE_AMBIGUITY literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_AMBIGUITY literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_AMBIGUITY literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
            } else {
                var exact=0,req=0,reqPass=0,withheld=0,wrong=0,valid=0,validWrong=0
                var boundary:[Double]=[]
                for (i,item) in corrections.enumerated() {
                    let (prefix,raw,target,required)=item
                    reset(prefix)
                    for c in raw {try type(c)}
                    XCTAssertEqual(doc.text,prefix+raw,"Unseen pre-boundary literal")
                    let before=ProcessInfo.processInfo.systemUptime
                    try type(" ")
                    boundary.append((ProcessInfo.processInfo.systemUptime-before)*1000)
                    let good=doc.text==prefix+target+" "
                    let unchanged=doc.text==prefix+raw+" "
                    if good{exact+=1}
                    else if unchanged{withheld+=1}
                    else{wrong+=1}
                    if raw==target{valid+=1;if !good {validWrong+=1}}
                    if required{req+=1;if good{reqPass+=1}}
                    print("SYNAPSE_AMBIGUITY correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_AMBIGUITY latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_AMBIGUITY correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
