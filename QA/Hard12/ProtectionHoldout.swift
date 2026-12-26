import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class ProtectionProxy: NSObject, UITextDocumentProxy {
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
final class ProtectionHoldout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","amortisation","amortisation",true),
        ("the ","amortization","amortization",true),
        ("the ","anaesthesia","anaesthesia",true),
        ("the ","anesthesia","anesthesia",true),
        ("the ","haemoglobin","haemoglobin",true),
        ("the ","hemoglobin","hemoglobin",true),
        ("the ","leukaemia","leukaemia",true),
        ("the ","leukemia","leukemia",true),
        ("an ","oestrogen","oestrogen",true),
        ("an ","estrogen","estrogen",true),
        ("the ","paediatric","paediatric",true),
        ("the ","pediatric","pediatric",true),
        ("the ","orthopaedic","orthopaedic",true),
        ("the ","orthopedic","orthopedic",true),
        ("the ","oesophagus","oesophagus",true),
        ("the ","esophagus","esophagus",true),
        ("the ","haematoma","haematoma",true),
        ("the ","hematoma","hematoma",true),
        ("a ","manoeuvre","manoeuvre",true),
        ("a ","maneuver","maneuver",true),
        ("an ","anachronism","anachronism",true),
        ("an ","inchoate","inchoate",true),
        ("a ","quiescent","quiescent",true),
        ("an ","effervescent","effervescent",true),
        ("a ","garrulous","garrulous",true),
        ("the ","perspicuity","perspicuity",true),
        ("a ","vicissitude","vicissitude",true),
        ("the ","obfuscation","obfuscation",true),
        ("a ","lugubrious","lugubrious",true),
        ("a ","mellifluous","mellifluous",true),
        ("an ","obsequious","obsequious",true),
        ("an ","antediluvian","antediluvian",true),
        ("the ","synecdoche","synecdoche",true),
        ("the ","metonymy","metonymy",true),
        ("an ","apocryphal","apocryphal",true),
        ("a ","palimpsest","palimpsest",true),
        ("the ","parsimony","parsimony",true),
        ("an ","insouciance","insouciance",true),
        ("the ","bradycardia","bradycardia",true),
        ("the ","dysphagia","dysphagia",true),
        ("the ","arrhythmia","arrhythmia",true),
        ("the ","erythrocyte","erythrocyte",true),
        ("the ","homeostasis","homeostasis",true),
        ("the ","idempotent","idempotent",true),
        ("the ","hypervisor","hypervisor",true),
        ("the ","backpressure","backpressure",true),
        ("the ","deserialise","deserialise",true),
        ("the ","cryptography","cryptography",true),
        ("the ","contoller","controller",true),
        ("the ","contracor","contractor",true),
        ("a ","magnificant","magnificent",true),
        ("the ","termostat","thermostat",true),
        ("a ","tempurature","temperature",true),
        ("the ","conveniance","convenience",true),
        ("the ","transperent","transparent",true),
        ("the ","replacment","replacement",true),
        ("a ","calcuation","calculation",true),
        ("the ","suggesstion","suggestion",true),
        ("a ","workstaiton","workstation",true),
        ("the ","experement","experiment",true),
        ("the ","responisble","responsible",true),
        ("our ","requirment","requirement",true),
        ("please ","submitt","submit",true),
        ("the ","charager","charger",true),
        ("this is ","realy","really",true),
        ("we ","havent","haven't",true),
        ("we ","couldnt","couldn't",true),
        ("the ","serivce","service",true),
        ("team ","marlowick","marlowick",true),
        ("team ","ravenstead","ravenstead",true),
        ("label ","kaverison","kaverison",true),
        ("label ","sunderwick","sunderwick",true),
        ("the ","complementary","complementary",true),
        ("the ","complimentary","complimentary",true),
        ("the ","historic","historic",true),
        ("the ","historical","historical",true),
        ("ref_","tempurature","tempurature",true),
        ("qa@","calcuation","calcuation",true),
        ("","fwiw","fwiw",true),
        ("","afaik","afaik",true),
        ("","iykwim","iykwim",true),
        ("bhai ","samajh","samajh",true),
        ("kal ","aaunga","aaunga",true),
        ("the ","defencive","defensive",false),
        ("the ","coloration","coloration",true),
        ("a ","continous","continuous",false),
        ("the ","multitask","multitask",true),
        ("the ","formaly","formally",false)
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
            let board=KeyboardViewController(),doc=ProtectionProxy()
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
                        print("SYNAPSE_PROTECTION literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_PROTECTION literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_PROTECTION literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_PROTECTION correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_PROTECTION latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_PROTECTION correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
