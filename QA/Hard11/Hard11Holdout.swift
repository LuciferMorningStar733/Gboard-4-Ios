import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard11Proxy: NSObject, UITextDocumentProxy {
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
final class Hard11Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the basic ","fizics","physics",true),
        ("a steep ","gradientt","gradient",true),
        ("the chemical ","kompound","compound",true),
        ("a typical ","sindrom","syndrome",true),
        ("the hotel ","restaraunt","restaurant",true),
        ("a useful ","teknik","technique",true),
        ("the wireless ","frequensy","frequency",true),
        ("the right ","quesion","question",true),
        ("the exact ","defenition","definition",true),
        ("the local ","comunity","community",true),
        ("the important ","responsibillity","responsibility",true),
        ("the safety ","recomendation","recommendation",true),
        ("the next ","oportunity","opportunity",true),
        ("the current ","enviroment","environment",true),
        ("the financial ","liabilty","liability",true),
        ("our retail ","buisness","business",true),
        ("the document ","referance","reference",true),
        ("a normal ","tempereture","temperature",true),
        ("the overall ","eficiency","efficiency",true),
        ("the final ","conclution","conclusion",true),
        ("the steering ","mecahnism","mechanism",true),
        ("the annual ","celebraton","celebration",true),
        ("the building ","architechture","architecture",true),
        ("the correct ","pronounciation","pronunciation",true),
        ("the project ","mangament","management",true),
        ("the system ","configration","configuration",true),
        ("an independent ","assesment","assessment",true),
        ("an effective ","comunication","communication",true),
        ("the complete ","registraton","registration",true),
        ("the important ","neccesity","necessity",true),
        ("the actual ","accomodation","accommodation",true),
        ("a detailed ","explaination","explanation",true),
        ("a suitable ","alternitive","alternative",true),
        ("the delivery ","arrangment","arrangement",true),
        ("the working ","conditon","condition",true),
        ("the electric ","conductivty","conductivity",true),
        ("the wireless ","transmision","transmission",true),
        ("the required ","calibaration","calibration",true),
        ("the company ","represantative","representative",true),
        ("the final ","cirtificate","certificate",true),
        ("the power ","generaton","generation",true),
        ("the software ","compatiblity","compatibility",true),
        ("a precise ","measurment","measurement",true),
        ("the project ","coordinationn","coordination",true),
        ("the website ","authentcation","authentication",true),
        ("our legal ","obligaton","obligation",true),
        ("a critical ","discrepency","discrepancy",true),
        ("the business ","renevue","revenue",true),
        ("the financial ","reconcilation","reconciliation",true),
        ("the product ","availabilitty","availability",true),
        ("a little ","shif","shif",false),
        ("a local ","clark","clark",false),
        ("the old ","smoth","smoth",false),
        ("the main ","trale","trale",false),
        ("the next ","proce","proce",false),
        ("the new ","feate","feate",false),
        ("the final ","sere","sere",false),
        ("the old ","cranse","cranse",false),
        ("the other ","plaet","plaet",false),
        ("the exact ","moter","moter",false),
        ("a fine ","slite","slite",false),
        ("the first ","rele","rele",false),
        ("this looks ","folty","folty",false),
        ("a cheap ","lense","lense",false),
        ("the latest ","recod","recod",false),
        ("the ","callisthenics","callisthenics",true),
        ("the ","defence","defence",true),
        ("the ","fulfilment","fulfilment",true),
        ("the ","catalogue","catalogue",true),
        ("the ","aeroplane","aeroplane",true),
        ("the ","sulphur","sulphur",true),
        ("the ","practise","practise",true),
        ("the ","licence","licence",true),
        ("the ","dioptre","dioptre",true),
        ("the ","centimetre","centimetre",true),
        ("a ","quaternion","quaternion",true),
        ("the ","isomorphism","isomorphism",true),
        ("the ","trigonometry","trigonometry",true),
        ("the ","spectrometry","spectrometry",true),
        ("the ","galvanometer","galvanometer",true),
        ("the ","thermocouple","thermocouple",true),
        ("the ","rheology","rheology",true),
        ("the ","hemostasis","hemostasis",true),
        ("the ","nephrology","nephrology",true),
        ("the ","chondrocyte","chondrocyte",true),
        ("the ","splanchnic","splanchnic",true),
        ("the ","pneumothorax","pneumothorax",true),
        ("the ","metatarsal","metatarsal",true),
        ("the ","osteotomy","osteotomy",true),
        ("the ","orthopaedic","orthopaedic",true),
        ("the ","microcontroller","microcontroller",true),
        ("the ","multiplexer","multiplexer",true),
        ("the ","eeprom","eeprom",true),
        ("the ","uart","uart",true),
        ("the ","bitrate","bitrate",true),
        ("the ","datagram","datagram",true),
        ("the ","monorepo","monorepo",true),
        ("the ","backpressure","backpressure",true),
        ("the ","deadlock","deadlock",true),
        ("the ","idempotency","idempotency",true),
        ("the ","namespace","namespace",true),
        ("the ","webpack","webpack",true),
        ("the ","kubernetes","kubernetes",true),
        ("the ","podman","podman",true),
        ("team ","navrick","navrick",true),
        ("the ","merovian","merovian",true),
        ("client ","ardevick","ardevick",true),
        ("haan ","pakka","pakka",true),
        ("bhai ","chalo","chalo",true),
        ("abhi ","dekhlo","dekhlo",true),
        ("kal ","aana","aana",true),
        ("yaar ","sahi","sahi",true),
        ("please ","rukja","rukja",true),
        ("lol ","imo","imo",true),
        ("bro ","ikr","ikr",true),
        ("the ","qa_112","qa_112",true),
        ("use ","x64","x64",true),
        ("the ","b2b","b2b",true),
        ("the ","v3beta","v3beta",true),
        ("the ","usb3","usb3",true),
        ("the ","ip65","ip65",true),
        ("the ","12v","12v",true),
        ("the ","rfc_854","rfc_854",true),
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
            let board=KeyboardViewController(),doc=Hard11Proxy()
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
                        print("SYNAPSE_HARD11 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD11 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD11 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD11 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD11 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD11 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
