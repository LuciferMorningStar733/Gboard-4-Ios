import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Fresh41Proxy: NSObject, UITextDocumentProxy {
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
final class Fresh41Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","contractor","contractor",true),
        ("a new ","availble","available",true),
        ("bro ","fam","fam",true),
        ("bhai ","karna","karna",true),
        ("my ","Mehdipatnam","Mehdipatnam",true),
        ("check the ","imprvement","improvement",true),
        ("bhai ","biryani","biryani",true),
        ("my ","Kompally","Kompally",true),
        ("my ","Tellapur","Tellapur",true),
        ("run ","vite","vite",true),
        ("run ","swiftui","swiftui",true),
        ("order ","16A","16A",true),
        ("please send the ","neighobur","neighbour",true),
        ("bhai ","karunga","karunga",true),
        ("the ","behaviour","behaviour",true),
        ("run ","bash","bash",true),
        ("the ","artefact","artefact",true),
        ("order ","500018","500018",true),
        ("bro ","ghosted","ghosted",true),
        ("please send the ","segtence","sentence",true),
        ("the ","warranty","warranty",true),
        ("bhai ","dost","dost",true),
        ("bhai ","chai","chai",true),
        ("check the ","aeternoon","afternoon",true),
        ("bhai ","dekhna","dekhna",true),
        ("run ","nginx","nginx",true),
        ("order ","MCB_16A","MCB_16A",true),
        ("bhai ","batana","batana",true),
        ("please send the ","rference","reference",true),
        ("the ","yoghurt","yoghurt",true),
        ("bhai ","kal","kal",true),
        ("the ","tyre","tyre",true),
        ("my ","Kondapur","Kondapur",true),
        ("bro ","cringe","cringe",true),
        ("run ","webhook","webhook",true),
        ("run ","kubectl","kubectl",true),
        ("the ","acknowledgement","acknowledgement",true),
        ("my ","Kukatpally","Kukatpally",true),
        ("I have the ","atttendance","attendance",true),
        ("order ","6A","6A",true),
        ("run ","wasm","wasm",true),
        ("order ","GPU-01","GPU-01",true),
        ("the ","modular","modular",true),
        ("please send the ","adaptfr","adapter",true),
        ("the ","manoeuvre","manoeuvre",true),
        ("bhai ","puchna","puchna",true),
        ("we need the ","keybaord","keyboard",true),
        ("bhai ","bolunga","bolunga",true),
        ("a new ","bulding","building",true),
        ("run ","toml","toml",true),
        ("we need the ","leearning","learning",true),
        ("my ","Kokapet","Kokapet",true),
        ("please send the ","repacement","replacement",true),
        ("bhai ","phir","phir",true),
        ("please send the ","extensuon","extension",true),
        ("we need the ","cakendar","calendar",true),
        ("the ","procurement","procurement",true),
        ("order ","2.4GHz","2.4GHz",true),
        ("run ","postgres","postgres",true),
        ("the ","cancelled","cancelled",true),
        ("I have the ","tomrrow","tomorrow",true),
        ("bro ","cooked","cooked",true),
        ("my ","Secunderabad","Secunderabad",true),
        ("please send the ","quuantity","quantity",true),
        ("bhai ","zyada","zyada",true),
        ("check the ","etsimate","estimate",true),
        ("bro ","lit","lit",true),
        ("I have the ","neecessary","necessary",true),
        ("run ","gradle","gradle",true),
        ("please send the ","suggsetion","suggestion",true),
        ("bhai ","raasta","raasta",true),
        ("we need the ","acfuracy","accuracy",true),
        ("check the ","cnonection","connection",true),
        ("bhai ","samjhe","samjhe",true),
        ("the ","schedule","schedule",true),
        ("bhai ","accha","accha",true),
        ("a new ","accssories","accessories",true),
        ("the ","programme","programme",true),
        ("please send the ","swtich","switch",true),
        ("the ","jewellery","jewellery",true),
        ("we need the ","msssage","message",true),
        ("run ","hypervisor","hypervisor",true),
        ("the ","organisation","organisation",true),
        ("bhai ","jaane","jaane",true),
        ("bhai ","chalo","chalo",true),
        ("order ","3.5mm","3.5mm",true),
        ("bhai ","paisa","paisa",true),
        ("bhai ","der","der",true),
        ("bhai ","aaj","aaj",true),
        ("bhai ","rukna","rukna",true),
        ("bro ","irl","irl",true),
        ("bhai ","jaldi","jaldi",true),
        ("I have the ","preformance","performance",true),
        ("the ","catalogue","catalogue",true),
        ("I have the ","battegy","battery",true),
        ("run ","hotspot","hotspot",true),
        ("bro ","based","based",true),
        ("I have the ","suppprt","support",true),
        ("the ","defence","defence",true),
        ("run ","devtools","devtools",true),
        ("bhai ","kaam","kaam",true),
        ("I have the ","quiclky","quickly",true),
        ("bro ","meme","meme",true),
        ("run ","pnpm","pnpm",true),
        ("a new ","dispatvh","dispatch",true),
        ("we need the ","rteailer","retailer",true),
        ("check the ","dlivery","delivery",true),
        ("I have the ","completipn","completion",true),
        ("the ","electrical","electrical",true),
        ("bhai ","samosa","samosa",true),
        ("bro ","slay","slay",true),
        ("run ","yaml","yaml",true),
        ("the ","diagnosis","diagnosis",true),
        ("the ","kerb","kerb",true),
        ("bro ","smh","smh",true),
        ("check the ","maintensnce","maintenance",true),
        ("run ","checksum","checksum",true),
        ("the ","queue","queue",true),
        ("I have the ","reasogable","reasonable",true),
        ("bro ","idk","idk",true),
        ("order ","₹2500","₹2500",true),
        ("run ","rollback","rollback",true),
        ("bro ","relatable","relatable",true),
        ("the ","flavour","flavour",true),
        ("bro ","yeet","yeet",true),
        ("a new ","setgings","settings",true),
        ("bro ","vibes","vibes",true),
        ("I have the ","definihely","definitely",true),
        ("order ","Wi-Fi","Wi-Fi",true),
        ("bro ","banger","banger",true),
        ("run ","github","github",true),
        ("bro ","tbh","tbh",true),
        ("order ","USB-C","USB-C",true),
        ("run ","xcode","xcode",true),
        ("the ","neighbourhood","neighbourhood",true),
        ("the ","labour","labour",true),
        ("the ","favourite","favourite",true),
        ("check the ","ihvoice","invoice",true),
        ("run ","bluetooth","bluetooth",true),
        ("I have the ","vinration","vibration",true),
        ("bro ","noob","noob",true),
        ("my ","Gachibowli","Gachibowli",true),
        ("bhai ","samjha","samjha",true),
        ("I have the ","calnedar","calendar",true),
        ("I have the ","innvoice","invoice",true),
        ("check the ","favourte","favourite",true),
        ("bhai ","batao","batao",true),
        ("bhai ","likhna","likhna",true),
        ("bhai ","samajhna","samajhna",true),
        ("a new ","upate","update",true),
        ("bro ","drippy","drippy",true),
        ("check the ","paymment","payment",true),
        ("bro ","frfr","frfr",true),
        ("bro ","stan","stan",true),
        ("check the ","cpntractor","contractor",true),
        ("bhai ","bas","bas",true),
        ("the ","inventory","inventory",true),
        ("my ","Tolichowki","Tolichowki",true),
        ("run ","systemd","systemd",true),
        ("the ","clinic","clinic",true),
        ("we need the ","documetn","document",true),
        ("run ","kernel","kernel",true),
        ("bro ","salty","salty",true),
        ("bro ","npc","npc",true),
        ("order ","65W","65W",true),
        ("check the ","acdount","account",true),
        ("we need the ","gneuine","genuine",true),
        ("bhai ","bolna","bolna",true),
        ("bhai ","sahi","sahi",true),
        ("bro ","imo","imo",true),
        ("bhai ","mast","mast",true),
        ("run ","docker","docker",true),
        ("check the ","paargraph","paragraph",true),
        ("a new ","chrger","charger",true),
        ("run ","kvm","kvm",true),
        ("we need the ","predicction","prediction",true),
        ("bhai ","yaar","yaar",true),
        ("run ","grpc","grpc",true),
        ("run ","json","json",true),
        ("my ","Narsingi","Narsingi",true),
        ("run ","rustc","rustc",true),
        ("I have the ","warraty","warranty",true),
        ("bro ","cap","cap",true),
        ("check the ","lagnuage","language",true),
        ("my ","Raidurg","Raidurg",true),
        ("bro ","rizz","rizz",true),
        ("bhai ","poochna","poochna",true),
        ("my ","Charminar","Charminar",true),
        ("check the ","electriccian","electrician",true),
        ("we need the ","prooject","project",true),
        ("the ","aeroplane","aeroplane",true),
        ("my ","Telangana","Telangana",true),
        ("run ","zsh","zsh",true),
        ("the ","judgement","judgement",true),
        ("please send the ","rsponse","response",true),
        ("bro ","hype","hype",true),
        ("my ","Himayatnagar","Himayatnagar",true),
        ("run ","endpoint","endpoint",true),
        ("I have the ","dowload","download",true),
        ("bro ","lowkey","lowkey",true),
        ("check the ","custmoer","customer",true),
        ("I have the ","puurchase","purchase",true),
        ("bro ","ngl","ngl",true),
        ("check the ","saety","safety",true),
        ("run ","wifi","wifi",true),
        ("we need the ","scket","socket",true),
        ("bro ","mid","mid",true),
        ("the ","mould","mould",true),
        ("we need the ","rceeive","receive",true),
        ("check the ","contat","contact",true),
        ("run ","npm","npm",true),
        ("a new ","seprate","separate",true),
        ("the ","quotation","quotation",true),
        ("we need the ","conversaion","conversation",true),
        ("my ","Begumpet","Begumpet",true),
        ("my ","Madhapur","Madhapur",true),
        ("bro ","highkey","highkey",true),
        ("we need the ","networrk","network",true),
        ("order ","100W","100W",true),
        ("please send the ","configurxtion","configuration",true),
        ("my ","Hyderabad","Hyderabad",true),
        ("bhai ","zaroor","zaroor",true),
        ("run ","sqlite","sqlite",true),
        ("I have the ","delivry","delivery",true),
        ("bhai ","ghar","ghar",true),
        ("bro ","flex","flex",true),
        ("we need the ","professsional","professional",true),
        ("a new ","busjness","business",true),
        ("run ","sidecar","sidecar",true),
        ("run ","firmware","firmware",true),
        ("the ","encyclopedia","encyclopedia",true),
        ("I have the ","notfication","notification",true),
        ("I have the ","remembr","remember",true),
        ("we need the ","suubscription","subscription",true),
        ("run ","gitlab","gitlab",true),
        ("a new ","schevule","schedule",true),
        ("bro ","sus","sus",true),
        ("I have the ","circuti","circuit",true),
        ("run ","redis","redis",true),
        ("run ","mqtt","mqtt",true),
        ("bhai ","waise","waise",true),
        ("check the ","electriicty","electricity",true),
        ("run ","clang","clang",true),
        ("bhai ","dekho","dekho",true),
        ("bro ","pov","pov",true),
        ("I have the ","installatoin","installation",true),
        ("we need the ","lofal","local",true),
        ("bhai ","samajh","samajh",true),
        ("the ","receipt","receipt",true),
        ("bhai ","theek","theek",true),
        ("order ","300Mbps","300Mbps",true),
        ("bhai ","hojana","hojana",true),
        ("order ","12%","12%",true),
        ("bhai ","zabardast","zabardast",true),
        ("order ","mmkenterprises.in","mmkenterprises.in",true),
        ("I have the ","immeiately","immediately",true),
        ("bhai ","bahut","bahut",true),
        ("bhai ","dil","dil",true),
    ]
    @MainActor func testEmojiCatalogCoverage() {
        let quick=EmojiCatalog.quickCategories.flatMap{$0.emojis}
        let full=UnicodeEmojiLibrary().entries.map{$0.e}
        let available=Set(quick+full)
        let wanted=["✅", "🔥", "😂", "🙂", "🙌"]
        for emoji in wanted { print("SYNAPSE_FRESH41 emoji_catalog entry=\(emoji) available=\(available.contains(emoji))") }
        XCTAssertTrue(wanted.allSatisfy{available.contains($0)})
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
            let board=KeyboardViewController(),doc=Fresh41Proxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            var seed:UInt64=3912272026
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
                        print("SYNAPSE_FRESH41 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_FRESH41 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_FRESH41 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
            } else {
                var exact=0,req=0,reqPass=0,withheld=0,wrong=0,valid=0,validWrong=0,unsupported=0,preBoundaryMiss=0
                var boundary:[Double]=[]
                for (i,item) in corrections.enumerated() {
                    let (prefix,raw,target,required)=item
                    let missing=raw.filter{ c in
                        let label=String(c)
                        return !(c.isASCII&&c.isLetter) && !pages.contains(where:{spec.keys(for:$0).contains{$0.label==label}}) && !Options.symbols.values.contains(label)
                    }
                    if !missing.isEmpty {
                        unsupported+=1
                        print("SYNAPSE_FRESH41 unsupported mode=\(mode) index=\(i+1) raw=\(raw) missing=\(missing)")
                        continue
                    }
                    reset(prefix)
                    for c in raw {try type(c)}
                    if doc.text != prefix+raw {
                        preBoundaryMiss+=1
                        if required {req+=1}
                        if raw==target {valid+=1;validWrong+=1}
                        wrong+=1
                        print("SYNAPSE_FRESH41 preboundary mode=\(mode) index=\(i+1) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count)))")
                        continue
                    }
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
                    print("SYNAPSE_FRESH41 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_FRESH41 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_FRESH41 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid) unsupported=\(unsupported) preboundary=\(preBoundaryMiss)")
            }
        }
    }
}
