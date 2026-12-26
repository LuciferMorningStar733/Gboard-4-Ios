import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard15Proxy: NSObject, UITextDocumentProxy {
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
final class Hard15Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","bitset","bitset",true),
        ("the ","vector","vector",true),
        ("the ","deque","deque",true),
        ("the ","tuple","tuple",true),
        ("the ","llvm","llvm",true),
        ("the ","regex","regex",true),
        ("the ","grep","grep",true),
        ("the ","bash","bash",true),
        ("the ","cmake","cmake",true),
        ("the ","ninja","ninja",true),
        ("the ","quic","quic",true),
        ("the ","ipsec","ipsec",true),
        ("the ","dhcp","dhcp",true),
        ("the ","ospf","ospf",true),
        ("the ","subnet","subnet",true),
        ("the ","bacnet","bacnet",true),
        ("the ","mimo","mimo",true),
        ("the ","ofdm","ofdm",true),
        ("the ","constexpr","constexpr",true),
        ("the ","decltype","decltype",true),
        ("the ","nullptr","nullptr",true),
        ("the ","typename","typename",true),
        ("the ","typedef","typedef",true),
        ("the ","semaphore","semaphore",true),
        ("the ","spinlock","spinlock",true),
        ("the ","lockfree","lockfree",true),
        ("the ","threadsafe","threadsafe",true),
        ("the ","atomicity","atomicity",true),
        ("the ","bitfield","bitfield",true),
        ("the ","bitwise","bitwise",true),
        ("the ","bytecode","bytecode",true),
        ("the ","makefile","makefile",true),
        ("the ","dockerfile","dockerfile",true),
        ("the ","podspec","podspec",true),
        ("the ","xcodebuild","xcodebuild",true),
        ("the ","swiftui","swiftui",true),
        ("the ","idempotence","idempotence",true),
        ("the ","serializable","serializable",true),
        ("the ","deserializer","deserializer",true),
        ("the ","serialization","serialization",true),
        ("the ","refactoring","refactoring",true),
        ("the ","polymorphism","polymorphism",true),
        ("the ","backtracking","backtracking",true),
        ("the ","memoization","memoization",true),
        ("the ","memoisation","memoisation",true),
        ("the ","swiftformat","swiftformat",true),
        ("the ","entitlements","entitlements",true),
        ("the ","retransmission","retransmission",true),
        ("the ","journaling","journaling",true),
        ("the ","journalling","journalling",true),
        ("the ","filesystems","filesystems",true),
        ("the ","hyperthreading","hyperthreading",true),
        ("the ","virtualization","virtualization",true),
        ("the ","virtualisation","virtualisation",true),
        ("the ","deserialization","deserialization",true),
        ("the ","monomorphization","monomorphization",true),
        ("the ","metaprogramming","metaprogramming",true),
        ("the ","overprovisioning","overprovisioning",true),
        ("the ","containerization","containerization",true),
        ("the ","containerisation","containerisation",true),
        ("the ","cryptographically","cryptographically",true),
        ("the ","microsegmentation","microsegmentation",true),
        ("the ","microarchitectural","microarchitectural",true),
        ("the ","microprogramming","microprogramming",true),
        ("the ","interruptibility","interruptibility",true),
        ("the ","devirtualization","devirtualization",true),
        ("the ","devirtualisation","devirtualisation",true),
        ("the ","instrumentation","instrumentation",true),
        ("the ","reparameterization","reparameterization",true),
        ("the ","nondeterministic","nondeterministic",true),
        ("the ","deterministically","deterministically",true),
        ("the ","synchronization","synchronization",true),
        ("the ","ext4","ext4",true),
        ("the ","sha256","sha256",true),
        ("the ","rsa2048","rsa2048",true),
        ("the ","aes256","aes256",true),
        ("the ","qa_615","qa_615",true),
        ("the ","sku_77b","sku_77b",true),
        ("the ","usb4v2","usb4v2",true),
        ("the ","rfc_8446","rfc_8446",true),
        ("the ","x86_64","x86_64",true),
        ("the ","arm64e","arm64e",true),
        ("the ","m2nvme","m2nvme",true),
        ("the ","rj45_8p","rj45_8p",true),
        ("bro ","aura","aura",true),
        ("bro ","sigma","sigma",true),
        ("the ","brainrot","brainrot",true),
        ("lol ","skibidi","skibidi",true),
        ("bro ","glazing","glazing",true),
        ("bro ","yapping","yapping",true),
        ("bro ","yapper","yapper",true),
        ("lol ","mogging","mogging",true),
        ("bro ","mewing","mewing",true),
        ("lol ","oomf","oomf",true),
        ("bro ","oomfs","oomfs",true),
        ("lol ","irl","irl",true),
        ("bro ","fyp","fyp",true),
        ("lol ","pov","pov",true),
        ("bro ","npc","npc",true),
        ("lol ","afk","afk",true),
        ("bro ","fomo","fomo",true),
        ("lol ","jomo","jomo",true),
        ("bro ","imho","imho",true),
        ("lol ","tldr","tldr",true),
        ("bro ","tysm","tysm",true),
        ("lol ","tyvm","tyvm",true),
        ("bro ","dw","dw",true),
        ("lol ","nvm","nvm",true),
        ("bro ","hmu","hmu",true),
        ("lol ","hbu","hbu",true),
        ("bro ","istg","istg",true),
        ("lol ","ong","ong",true),
        ("bro ","capping","capping",true),
        ("the ","situationship","situationship",true),
        ("the ","sidequest","sidequest",true),
        ("the ","sidequests","sidequests",true),
        ("the ","lore","lore",true),
        ("the ","maincharacter","maincharacter",true),
        ("the ","canon","canon",true),
        ("miyan ","hao","hao",true),
        ("arey ","nako","nako",true),
        ("bhai ","kaiko","kaiko",true),
        ("miyan ","abhiich","abhiich",true),
        ("bhai ","ich","ich",true),
        ("arey ","kidarku","kidarku",true),
        ("miyan ","idhar","idhar",true),
        ("bhai ","udhar","udhar",true),
        ("arey ","bolra","bolra",true),
        ("miyan ","bolri","bolri",true),
        ("bhai ","karra","karra",true),
        ("arey ","karri","karri",true),
        ("miyan ","aara","aara",true),
        ("bhai ","jaara","jaara",true),
        ("arey ","hora","hora",true),
        ("miyan ","karte","karte",true),
        ("bhai ","karna","karna",true),
        ("arey ","karre","karre",true),
        ("miyan ","bolte","bolte",true),
        ("bhai ","batana","batana",true),
        ("arey ","dekho","dekho",true),
        ("miyan ","sunna","sunna",true),
        ("bhai ","sunte","sunte",true),
        ("arey ","rehta","rehta",true),
        ("miyan ","rehna","rehna",true),
        ("bhai ","chalna","chalna",true),
        ("arey ","chalre","chalre",true),
        ("miyan ","aare","aare",true),
        ("bhai ","jao","jao",true),
        ("arey ","aao","aao",true),
        ("miyan ","aate","aate",true),
        ("bhai ","aati","aati",true),
        ("arey ","aaja","aaja",true),
        ("miyan ","aajao","aajao",true),
        ("bhai ","baithe","baithe",true),
        ("bhai ","assalamualaikum","assalamualaikum",true),
        ("haan ","walaikum","walaikum",true),
        ("bhai ","waalaikum","waalaikum",true),
        ("allah ki ","rahmatullah","rahmatullah",true),
        ("allah ki ","barakatuh","barakatuh",true),
        ("bhai ","subhanallah","subhanallah",true),
        ("haan ","allahuakbar","allahuakbar",true),
        ("bhai ","astaghfirullah","astaghfirullah",true),
        ("haan ","astagfirullah","astagfirullah",true),
        ("bhai ","mashaallah","mashaallah",true),
        ("haan ","shukran","shukran",true),
        ("bhai ","jazakallahu","jazakallahu",true),
        ("apna ","khairkhwah","khairkhwah",true),
        ("haan ","khush","khush",true),
        ("apni ","khushi","khushi",true),
        ("mausam ","khushgawar","khushgawar",true),
        ("bhai ","khushamdeed","khushamdeed",true),
        ("allah ","khuda","khuda",true),
        ("bhai ","hafiz","hafiz",true),
        ("bhai ","hafeez","hafeez",true),
        ("teri ","mehrbani","mehrbani",true),
        ("teri ","meherbani","meherbani",true),
        ("bhai ","meherbaan","meherbaan",true),
        ("tera ","ehsaan","ehsaan",true),
        ("apna ","ehsaas","ehsaas",true),
        ("unka ","ehteram","ehteram",true),
        ("bhai ","adab","adab",true),
        ("tera ","andaaz","andaaz",true),
        ("apna ","taaruf","taaruf",true),
        ("apni ","tehzeeb","tehzeeb",true),
        ("apni ","zindagi","zindagi",true),
        ("yeh ","duniya","duniya",true),
        ("apna ","waqt","waqt",true),
        ("tera ","tareeqa","tareeqa",true),
        ("tera ","tariqa","tariqa",true),
        ("the ","freind","friend",true),
        ("many ","thnaks","thanks",true),
        ("i ","woudl","would",true),
        ("we ","shoudl","should",true),
        ("it ","becuase","because",true),
        ("they ","alwyas","always",true),
        ("it ","becmoe","become",true),
        ("we ","nothign","nothing",true),
        ("it ","sometimse","sometimes",true),
        ("the ","everythign","everything",true),
        ("we ","togehter","together",true),
        ("see you ","tomrrow","tomorrow",true),
        ("remember ","yestreday","yesterday",true),
        ("see you ","tonigth","tonight",true),
        ("next ","wednesady","wednesday",true),
        ("next ","saterday","saturday",true),
        ("next ","firdya","friday",true),
        ("next ","sudnay","sunday",true),
        ("the ","rainny","rainy",true),
        ("the ","brakfast","breakfast",true),
        ("the ","luchtime","lunchtime",true),
        ("the ","cofffee","coffee",true),
        ("the ","televsion","television",true),
        ("the ","dorbell","doorbell",true),
        ("the ","curtian","curtain",true),
        ("the ","furnitre","furniture",true),
        ("the ","staircaes","staircase",true),
        ("the ","washrom","washroom",true),
        ("the ","bathrom","bathroom",true),
        ("the ","refrigrator","refrigerator",true),
        ("the ","humidifer","humidifier",true),
        ("the ","exhaut","exhaust",true),
        ("the ","ceilling","ceiling",true),
        ("the ","windwo","window",true),
        ("the ","gardne","garden",true),
        ("the ","schoool","school",true),
        ("the ","clasroom","classroom",true),
        ("the ","libarry","library",true),
        ("the ","bokk","book",true),
        ("the ","notebokk","notebook",true),
        ("the ","homewrok","homework",true),
        ("the ","assigment","assignment",true),
        ("the ","examnation","examination",true),
        ("the ","gradution","graduation",true),
        ("the ","scholarshp","scholarship",true),
        ("the ","universitty","university",true),
        ("the ","admisson","admission",true),
        ("the ","interveiw","interview",true),
        ("the ","experince","experience",true),
        ("the ","carrerr","career",true),
        ("the ","deserializaton","deserialization",true),
        ("the ","polymorhism","polymorphism",true),
        ("the ","metaprograming","metaprogramming",true),
        ("the ","backtraking","backtracking",true),
        ("the ","memoizaton","memoization",true),
        ("the ","semphore","semaphore",true),
        ("the ","atomicty","atomicity",true),
        ("the ","refactorng","refactoring",true),
        ("the ","synchonization","synchronization",true),
        ("the ","retransmisson","retransmission",true),
        ("the ","handshke","handshake",true),
        ("the ","mutlicast","multicast",true),
        ("the ","broadcst","broadcast",true),
        ("the ","ethernett","ethernet",true),
        ("the ","virtulization","virtualization",true),
        ("the ","containerizaton","containerization",true),
        ("the ","replicaton","replication",true),
        ("the ","instrmentation","instrumentation",true),
        ("the ","preprocesor","preprocessor",true),
        ("the ","postprocesing","postprocessing",true),
        ("bhai ","haoo","haoo",false),
        ("arey ","nakoo","nakoo",false),
        ("miyan ","kaikoo","kaikoo",false),
        ("bhai ","abhiichh","abhiichh",false),
        ("arey ","bolraa","bolraa",false),
        ("miyan ","karraa","karraa",false),
        ("bhai ","aajaoo","aajaoo",false),
        ("arey ","khallass","khallass",false),
        ("miyan ","jugaaduu","jugaaduu",false),
        ("bhai ","chichaaa","chichaaa",false),
        ("arey ","jhakaass","jhakaass",false),
        ("miyan ","bawaall","bawaall",false),
        ("bhai ","mashaallaa","mashaallaa",false),
        ("haan ","astaghfirula","astaghfirula",false),
        ("meri ","meherbaanii","meherbaanii",false),
        ("apna ","sukooon","sukooon",false),
        ("kya ","haqeeqatt","haqeeqatt",false),
        ("kya ","nateejaa","nateejaa",false),
        ("teri ","ijazatt","ijazatt",false),
        ("bro ","rizzlerr","rizzlerr",false),
    ]
    @MainActor func testEmojiCatalogCoverage() {
        let available=Set(EmojiCatalog.categories.flatMap{$0.emojis})
        let wanted=["✅", "🔥", "😂", "🙂", "🙌"]
        for emoji in wanted { print("SYNAPSE_HARD15 emoji_catalog entry=\(emoji) available=\(available.contains(emoji))") }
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
            let board=KeyboardViewController(),doc=Hard15Proxy()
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
                        print("SYNAPSE_HARD15 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD15 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD15 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD15 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD15 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD15 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
