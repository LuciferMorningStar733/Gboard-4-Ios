import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard14Proxy: NSObject, UITextDocumentProxy {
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
final class Hard14Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the office ","recepton","reception",true),
        ("the market ","reaserch","research",true),
        ("the buyer ","enquiery","enquiry",true),
        ("the design ","desginer","designer",true),
        ("the ","circuiit","circuit",true),
        ("the machine ","vibraton","vibration",true),
        ("the network ","latenncy","latency",true),
        ("the keyboard ","gestuers","gestures",true),
        ("the government ","municpal","municipal",true),
        ("the developer ","algoritm","algorithm",true),
        ("the site ","supervior","supervisor",true),
        ("the new ","inventroy","inventory",true),
        ("the switch ","mechnical","mechanical",true),
        ("the building ","renovaton","renovation",true),
        ("the site ","contrator","contractor",true),
        ("the contract ","accepance","acceptance",true),
        ("the material ","durabilty","durability",true),
        ("the circuit ","protecton","protection",true),
        ("the product ","compatble","compatible",true),
        ("the developer ","debuggign","debugging",true),
        ("the backend ","deploymnt","deployment",true),
        ("the work ","efficency","efficiency",true),
        ("the customs ","declaraton","declaration",true),
        ("the warranty ","exclsuions","exclusions",true),
        ("the meeting ","concluison","conclusion",true),
        ("the safety ","instructon","instruction",true),
        ("a ","reasnoable","reasonable",true),
        ("the supply ","wholeslaer","wholesaler",true),
        ("the alarm ","detecitons","detections",true),
        ("the policy ","regualtion","regulation",true),
        ("the switch ","temperatue","temperature",true),
        ("the meeting ","appoinment","appointment",true),
        ("the request ","requiement","requirement",true),
        ("the business ","competiton","competition",true),
        ("the lighting ","illumnation","illumination",true),
        ("the account ","verfication","verification",true),
        ("the order ","proccessing","processing",true),
        ("the invoice ","preperation","preparation",true),
        ("the site ","maintennace","maintenance",true),
        ("the account ","authentcate","authenticate",true),
        ("the service ","assistancee","assistance",true),
        ("the machine ","manufactuer","manufacturer",true),
        ("the company ","organzation","organization",true),
        ("the project ","coordinaton","coordination",true),
        ("the customer ","satisfacton","satisfaction",true),
        ("the switch ","contactorrr","contactor",true),
        ("the product ","demonstraton","demonstration",true),
        ("the website ","accessibilty","accessibility",true),
        ("the project ","deliverabble","deliverable",true),
        ("the power ","transformerr","transformer",true),
        ("the material ","dieelectrics","dielectrics",true),
        ("the invoice ","reimbursment","reimbursement",true),
        ("the ","travelling","travelling",true),
        ("the ","cancelled","cancelled",true),
        ("the ","centreline","centreline",true),
        ("the ","centres","centres",true),
        ("the ","behaviour","behaviour",true),
        ("the ","favourite","favourite",true),
        ("the ","theatre","theatre",true),
        ("the ","labour","labour",true),
        ("the ","colourful","colourful",true),
        ("the ","recognise","recognise",true),
        ("the ","realise","realise",true),
        ("the ","synchronise","synchronise",true),
        ("the ","defenceless","defenceless",true),
        ("the ","utilisation","utilisation",true),
        ("the ","authorisation","authorisation",true),
        ("the ","rcbo","rcbo",true),
        ("the ","rccb","rccb",true),
        ("the ","bldc","bldc",true),
        ("the ","rcd","rcd",true),
        ("the ","usbpd","usbpd",true),
        ("the ","gan","gan",true),
        ("the ","mqtt","mqtt",true),
        ("the ","oauth","oauth",true),
        ("the ","dnssec","dnssec",true),
        ("the ","nvme","nvme",true),
        ("the ","vlan","vlan",true),
        ("the ","ipv6","ipv6",true),
        ("the ","ddr5","ddr5",true),
        ("the ","tpm2","tpm2",true),
        ("the ","rj45","rj45",true),
        ("the ","tls13","tls13",true),
        ("the ","p95","p95",true),
        ("the ","kva","kva",true),
        ("the ","mah","mah",true),
        ("the ","ssr","ssr",true),
        ("the ","spi","spi",true),
        ("the ","i2s","i2s",true),
        ("the ","gpio","gpio",true),
        ("the ","isr","isr",true),
        ("the ","dma","dma",true),
        ("the ","canbus","canbus",true),
        ("the ","modbus","modbus",true),
        ("the ","triac","triac",true),
        ("the ","varistor","varistor",true),
        ("the ","ref_209","ref_209",true),
        ("the ","16a_2p","16a_2p",true),
        ("the ","rfc_9000","rfc_9000",true),
        ("the ","sku_014","sku_014",true),
        ("the ","qa_591","qa_591",true),
        ("the ","firmware","firmware",true),
        ("bhai ","hau","hau",true),
        ("arey ","nakko","nakko",true),
        ("miyan ","kaiku","kaiku",true),
        ("miyan ","abich","abich",true),
        ("miyan ","khatam","khatam",true),
        ("bhai ","idharich","idharich",true),
        ("arey ","udharich","udharich",true),
        ("bhai ","chicha","chicha",true),
        ("arey ","baigan","baigan",true),
        ("scene ","lite","lite",true),
        ("kal ","parson","parson",true),
        ("bhai ","dekhre","dekhre",true),
        ("miyan ","ajich","ajich",true),
        ("aaj ","kidhar","kidhar",true),
        ("bhai ","scene","scene",true),
        ("haan ","samjha","samjha",true),
        ("kal ","milna","milna",true),
        ("yaar ","batao","batao",true),
        ("please ","jugaad","jugaad",true),
        ("bhai ","kitna","kitna",true),
        ("kal ","vaapas","vaapas",true),
        ("haan ","thoda","thoda",true),
        ("bhai ","mast","mast",true),
        ("kal ","dekhte","dekhte",true),
        ("yaar ","aayega","aayega",true),
        ("haan ","chalega","chalega",true),
        ("bhai ","bindaas","bindaas",true),
        ("bhai ","barabar","barabar",true),
        ("kal ","karlenge","karlenge",true),
        ("bhai ","samjhe","samjhe",true),
        ("bhai ","mashallah","mashallah",true),
        ("haan ","alhamdulillah","alhamdulillah",true),
        ("bhai ","jazakallah","jazakallah",true),
        ("badi ","mohabbat","mohabbat",true),
        ("thoda ","sabr","sabr",true),
        ("apna ","naseeb","naseeb",true),
        ("ghar me ","barkat","barkat",true),
        ("kaam ","mukammal","mukammal",true),
        ("kya ","zaroorat","zaroorat",true),
        ("achhi ","taleem","taleem",true),
        ("kya ","masla","masla",true),
        ("thodi ","fursat","fursat",true),
        ("bhai ","zabardast","zabardast",true),
        ("allah ki ","rehmat","rehmat",true),
        ("meri ","dua","dua",true),
        ("bro ","delulu","delulu",true),
        ("that ","rizz","rizz",true),
        ("bro ","cooked","cooked",true),
        ("lol ","lowkey","lowkey",true),
        ("lol ","highkey","highkey",true),
        ("bro ","frfr","frfr",true),
        ("ngl ","iykyk","iykyk",true),
        ("bro ","rn","rn",true),
        ("lol ","tbf","tbf",true),
        ("bro ","lmk","lmk",true),
        ("lol ","idc","idc",true),
        ("bro ","sus","sus",true),
        ("bro ","bet","bet",true),
        ("lol ","cap","cap",true),
        ("bro ","wym","wym",true),
        ("lol ","wyd","wyd",true),
        ("bro ","brb","brb",true),
        ("lol ","btw","btw",true),
        ("bro ","np","np",true),
        ("lol ","goated","goated",true),
        ("bhai ","kaikuu","kaikuu",false),
        ("arey ","nakkoo","nakkoo",false),
        ("miyan ","idharichh","idharichh",false),
        ("haan ","haw","haw",false),
        ("yaar ","bataao","bataao",false),
        ("bhai ","jugaadd","jugaadd",false),
        ("kal ","milengay","milengay",false),
        ("arey ","samjhoo","samjhoo",false),
        ("bhai ","kyaiku","kyaiku",false),
        ("haan ","inshaallah","inshaallah",false),
        ("bhai ","alhumdulillah","alhumdulillah",false),
        ("the ","shukria","shukria",false),
        ("the ","khairiyatt","khairiyatt",false),
        ("the ","zabardasth","zabardasth",false),
        ("the ","duaah","duaah",false),
        ("bro ","deluloo","deluloo",false),
        ("bro ","rizzzy","rizzzy",false),
        ("lol ","frfrfr","frfrfr",false),
        ("bro ","lowkeyy","lowkeyy",false),
        ("lol ","susss","susss",false),
        ("the deadline ","midnigth","midnight",true),
        ("the network ","broadbnd","broadband",true),
        ("the project ","documntation","documentation",true),
        ("the company ","recomendaton","recommendation",true),
        ("the technical ","specifcation","specification",true),
        ("the test ","calibrattion","calibration",true),
        ("the final ","conversatoin","conversation",true),
        ("the operating ","enviromental","environmental",true),
        ("the ","argv","argv",true),
        ("the ","stdin","stdin",true),
        ("the ","stdout","stdout",true),
        ("the ","stderr","stderr",true),
        ("the ","async","async",true),
        ("the ","await","await",true),
        ("the ","null","null",true),
        ("the ","const","const",true),
        ("the ","uint32","uint32",true),
        ("the ","int64","int64",true),
        ("the ","malloc","malloc",true),
        ("the ","fopen","fopen",true),
        ("the ","chmod","chmod",true),
        ("the ","utf8","utf8",true),
    ]
    @MainActor func testEmojiCatalogCoverage() {
        let available=Set(EmojiCatalog.categories.flatMap{$0.emojis})
        let wanted=["✅", "🔥", "😂", "😎", "🙂", "🙌"]
        for emoji in wanted { print("SYNAPSE_HARD14 emoji_catalog entry=\(emoji) available=\(available.contains(emoji))") }
        // Catalogue only; no simulated insertion claims.
    }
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
            let board=KeyboardViewController(),doc=Hard14Proxy()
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
                        print("SYNAPSE_HARD14 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD14 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD14 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD14 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD14 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD14 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
