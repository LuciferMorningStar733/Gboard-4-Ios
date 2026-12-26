import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class HoldoutProxy: NSObject, UITextDocumentProxy {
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
final class IndependentHoldout: XCTestCase {
    // Immutable independently authored corpus, source 2685006f, SHA-256 6a077861b4d0a063641af33e25d99e1e441a3a18ed04adb0567f3995d4a7e8d3.
    private let literals=[
        "we should leave after lunch",
        "turn the monitor on first",
        "can you check the address",
        "the parcel should arrive tomorrow",
        "please confirm the schedule",
        "this plan needs one more review",
        "bhai kal subah milenge",
        "haan yaar abhi busy hu",
        "acha chalo baad mein",
        "arre mujhe bata dena",
        "lol wait one sec",
        "omg brb need coffee",
        "yep idk about that",
        "nah i will ask later",
        "please add one more line",
        "2.5% discount",
        "₹1,899.75 per box",
        "65W/100W USB-C",
        "Room B-204 (West)",
        "AC 230V @ 50Hz",
        "model AB_204",
        "qa+test@example.org",
        "35°C & 80% RH",
        "A/B test #7",
        "6A -> 16A",
        "£12.50 + €9",
        "(5*3)=15",
        "don’t change it",
        "“yes”, she said",
        "ETA: 11:45 AM"
    ]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","adress","address",true),
        ("please ","confrim","confirm",true),
        ("we can ","definately","definitely",true),
        ("a quick ","responce","response",true),
        ("the ","occurence","occurrence",true),
        ("an ","apointment","appointment",true),
        ("the ","enviroment","environment",true),
        ("please ","seperate","separate",true),
        ("we need ","equipement","equipment",true),
        ("the ","delivary","delivery",true),
        ("very ","necesary","necessary",true),
        ("she ","beleives","believes",true),
        ("my ","freind","friend",true),
        ("a ","suprise","surprise",true),
        ("the ","littel","little",true),
        ("your ","reqeust","request",true),
        ("the ","maintenence","maintenance",true),
        ("please ","recomend","recommend",true),
        ("an ","intersting","interesting",true),
        ("the ","reciept","receipt",true),
        ("the ","calender","calendar",false),
        ("the ","calue","value",false),
        ("at the ","tine","time",false),
        ("we are ","leavimg","leaving",false),
        ("please ","checl","check",false),
        ("this is ","reallt","really",false),
        ("more ","impirtant","important",false),
        ("do it ","quicjly","quickly",false),
        ("go ","straigjt","straight",false),
        ("the ","conection","connection",false),
        ("I will ","accept","accept",true),
        ("everyone ","except","except",true),
        ("your ","advice","advice",true),
        ("please ","advise","advise",true),
        ("a ","stationary","stationary",true),
        ("the ","stationery","stationery",true),
        ("they ","lead","lead",true),
        ("she ","led","led",true),
        ("the ","dessert","dessert",true),
        ("a ","desert","desert",true),
        ("this is ","quite","quite",true),
        ("stay ","quiet","quiet",true),
        ("the ","affect","affect",true),
        ("some ","effect","effect",true),
        ("the ","principal","principal",true),
        ("the ","principle","principle",true),
        ("bhai ","sunna","sunna",true),
        ("kal ","subah","subah",true),
        ("haan ","theek","theek",true),
        ("mujhe ","batana","batana",true),
        ("abhi ","rukna","rukna",true),
        ("yeh ","matlab","matlab",true),
        ("arre ","chalo","chalo",true),
        ("okay ","yaaron","yaaron",true),
        ("","iykyk","iykyk",true),
        ("","imo","imo",true),
        ("we ","shouldnt","shouldn't",true),
        ("I ","didnt","didn't",true),
        ("","wont","won't",false),
        ("she ","isnt","isn't",true),
        ("","youll","you'll",false),
        ("","were","were",true),
        ("we will ","pickup","pickup",true),
        ("please ","pickitup","pick it up",false),
        ("the ","website","website",true),
        ("please ","checkin","check in",false),
        ("today ","rightnow","right now",false),
        ("","nevermind","never mind",false),
        ("case_","confrim","confrim",true),
        ("qa@","adress","adress",true)
    ]
    private let swipeWords=[
        "quotation", "percentage", "temperature", "procurement", "electrical", "apartment", "schedule", "supplier", "authentic", "wireless", "charger", "installation", "planning", "tomorrow", "browser", "connection", "documentation", "silently", "delivery", "receipt", "availability", "counter", "serviceable", "enquiry", "refurbish", "catalogue", "designer", "inspection", "carefully", "recommendation", "maintenance", "configuration"
    ]
    @MainActor func testUnseenLiteralAndCorrections() throws {
        let spec=LayoutSpec.loadBundled()
        let pages:[KeyboardPage]=[.letters,.symbols,.symbols2]
        for mode in [0,1,2] {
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
            let board=KeyboardViewController(),doc=HoldoutProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            func hit(_ k:KeySpec)throws {
                if mode==1 {board.canvasDidTapKey(k)}
                else {
                    canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                    let pt=CGPoint(x:k.cx*canvas.bounds.width,y:k.cy*canvas.bounds.height)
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
                        print("SYNAPSE_HOLDOUT literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HOLDOUT literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HOLDOUT literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
            } else {
                var exact=0,req=0,reqPass=0,withheld=0,wrong=0,valid=0,validWrong=0
                for (i,item) in corrections.enumerated() {
                    let (prefix,raw,target,required)=item
                    reset(prefix)
                    for c in raw {try type(c)}
                    XCTAssertEqual(doc.text,prefix+raw,"Unseen pre-boundary literal")
                    try type(" ")
                    let good=doc.text==prefix+target+" "
                    let unchanged=doc.text==prefix+raw+" "
                    if good{exact+=1}
                    else if unchanged{withheld+=1}
                    else{wrong+=1}
                    if raw==target{valid+=1;if !good {validWrong+=1}}
                    if required{req+=1;if good{reqPass+=1}}
                    print("SYNAPSE_HOLDOUT correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                print("SYNAPSE_HOLDOUT correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
    @MainActor func testUnseenSwipePaths() throws {
        let engine=OfflineEngineWrapper()
        _=engine.suggestSync(token:"ready")
        let spec=LayoutSpec.loadBundled(), keys=spec.keys(for:.letters)
        for duration in [103.0,350.0] {
            var top1=0,top3=0,empty=0
            var elapsed=[Double]()
            for word in swipeWords {
                let centers=try word.map { ch -> CGPoint in let k=try XCTUnwrap(keys.first{$0.id=="char_"+String(ch)});return CGPoint(x:k.cx,y:k.cy) }
                var raw=[centers[0]]
                for (a,b) in zip(centers,centers.dropFirst()) {for f:CGFloat in [0.15,0.38,0.82,1.0]{raw.append(CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f))}}
                let times=raw.indices.map { i in duration*pow(Double(i)/Double(max(1,raw.count-1)),1.31) }
                let began=CACurrentMediaTime()
                let results=engine.decodeSwipeSync(points:raw,durationMs:duration,times:times,aspect:0.62)
                elapsed.append((CACurrentMediaTime()-began)*1000)
                let first=results.first?.word.lowercased()==word
                let three=results.contains{$0.word.lowercased()==word}
                if first{top1+=1};if three{top3+=1};if results.isEmpty{empty+=1}
                print("SYNAPSE_HOLDOUT swipe duration=\(duration) word=\(word) first=\(results.first?.word ?? "<none>") top3=\(three)")
            }
            let sorted=elapsed.sorted()
            print("SYNAPSE_HOLDOUT swipe summary duration=\(duration) top1=\(top1)/\(swipeWords.count) top3=\(top3)/\(swipeWords.count) empty=\(empty) decode-p95=\(sorted[min(sorted.count-1,Int(Double(sorted.count)*0.95))])")
        }
    }
}
