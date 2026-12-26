import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard12Proxy: NSObject, UITextDocumentProxy {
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
final class Hard12Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the emergency ","evacution","evacuation",true),
        ("the electrician ","aprentice","apprentice",true),
        ("a brief ","annoucement","announcement",true),
        ("the property ","valuaton","valuation",true),
        ("an essential ","preconditon","precondition",true),
        ("the actual ","inconsistancy","inconsistency",true),
        ("the material ","compostion","composition",true),
        ("the pressure ","regulater","regulator",true),
        ("the retail ","wholsaler","wholesaler",true),
        ("the business ","proprietorrr","proprietor",true),
        ("a secure ","passwrod","password",true),
        ("the order ","confrimation","confirmation",true),
        ("the invoice ","ammount","amount",true),
        ("the reception ","receptonist","receptionist",true),
        ("the device ","batterry","battery",true),
        ("the final ","evalution","evaluation",true),
        ("the company ","distributon","distribution",true),
        ("the time ","intervall","interval",true),
        ("the keyboard ","responsivness","responsiveness",true),
        ("the working ","effortt","effort",true),
        ("the access ","permision","permission",true),
        ("the data ","encrypton","encryption",true),
        ("the electrical ","resistence","resistance",true),
        ("a precise ","descripton","description",true),
        ("the new ","feauture","feature",true),
        ("the monthly ","invetory","inventory",true),
        ("the planned ","maintanance","maintenance",true),
        ("the software ","develpment","development",true),
        ("the newer ","recomended","recommended",true),
        ("the ","counterparty","counterparty",true),
        ("the ","disbursement","disbursement",true),
        ("the ","escutcheon","escutcheon",true),
        ("the ","polycarbonate","polycarbonate",true),
        ("the ","electroluminescence","electroluminescence",true),
        ("the ","viscoelastic","viscoelastic",true),
        ("the ","metallurgy","metallurgy",true),
        ("the ","cryogenics","cryogenics",true),
        ("the ","dielectric","dielectric",true),
        ("the ","conductance","conductance",true),
        ("the ","saponification","saponification",true),
        ("the ","photosynthesis","photosynthesis",true),
        ("the ","haematology","haematology",true),
        ("the ","aetiology","aetiology",true),
        ("the ","anaemia","anaemia",true),
        ("the ","paediatric","paediatric",true),
        ("the ","estrogenic","estrogenic",true),
        ("the ","pathogenesis","pathogenesis",true),
        ("the ","glycaemic","glycaemic",true),
        ("the ","organisational","organisational",true),
        ("the ","reorganisation","reorganisation",true),
        ("the ","acknowledgement","acknowledgement",true),
        ("team ","drelvian","drelvian",true),
        ("client ","ravostin","ravostin",true),
        ("bhai ","theek","theek",true),
        ("haan ","achha","achha",true),
        ("kal ","dekhna","dekhna",true),
        ("please ","jaldi","jaldi",true),
        ("yaar ","samjho","samjho",true),
        ("bro ","smh","smh",true),
        ("the ","ttyl","ttyl",true),
        ("the ","qa_120","qa_120",true),
        ("the ","k8s","k8s",true),
        ("the ","rfc_2616","rfc_2616",true),
        ("the ","usb4","usb4",true),
        ("the ","rev2b","rev2b",true),
        ("the ","sku_001","sku_001",true),
        ("the ","2bhk","2bhk",true),
        ("the old ","firse","firse",false),
        ("a little ","breth","breth",false),
        ("the next ","clase","clase",false),
        ("the main ","pase","pase",false),
        ("the new ","creater","creater",false),
        ("the late ","reslt","reslt",false),
        ("the correct ","repor","repor",false),
        ("a new ","sumber","sumber",false),
        ("the old ","crone","crone",false),
        ("the exact ","cote","cote",false),
        ("the ","abeyant","abeyant",true),
        ("the ","accrual","accrual",true),
        ("the ","adjunct","adjunct",true),
        ("the ","apparat","apparat",true),
        ("the ","atavism","atavism",true),
        ("the ","bailiff","bailiff",true),
        ("the ","benthic","benthic",true),
        ("the ","caldera","caldera",true),
        ("the ","cambium","cambium",true),
        ("the ","chassis","chassis",true),
        ("the ","conduit","conduit",true),
        ("the ","dactyls","dactyls",true),
        ("the ","diorama","diorama",true),
        ("the ","dormers","dormers",true),
        ("the ","epitome","epitome",true),
        ("the ","farrago","farrago",true),
        ("the ","fissure","fissure",true),
        ("the ","grommet","grommet",true),
        ("the ","helical","helical",true),
        ("the ","inertia","inertia",true),
        ("the ","agglomeration","agglomeration",true),
        ("the ","amplification","amplification",true),
        ("the ","anticoagulant","anticoagulant",true),
        ("the ","biodegradable","biodegradable",true),
        ("the ","circumference","circumference",true),
        ("the ","conglomerates","conglomerates",true),
        ("the ","conscientious","conscientious",true),
        ("the ","constellation","constellation",true),
        ("the ","decontaminate","decontaminate",true),
        ("the ","decompression","decompression",true),
        ("the ","deterioration","deterioration",true),
        ("the ","disembarkment","disembarkment",true),
        ("the ","electroplated","electroplated",true),
        ("the ","encapsulation","encapsulation",true),
        ("the ","entomological","entomological",true),
        ("the ","environmental","environmental",true),
        ("the ","fortification","fortification",true),
        ("the ","haematologist","haematologist",true),
        ("the ","hydrodynamics","hydrodynamics",true),
        ("the ","incarceration","incarceration",true),
        ("the account ","accuont","account",true),
        ("the delivery ","delevry","delivery",true),
        ("the printer ","printre","printer",true),
        ("the service ","servcie","service",true),
        ("the invoice ","invioce","invoice",true),
        ("the customer ","custmer","customer",true),
        ("the message ","mesasge","message",true),
        ("the kitchen ","kithcen","kitchen",true),
        ("the package ","pacakge","package",true),
        ("the holiday ","holidya","holiday",true),
        ("the payment ","paymnet","payment",true),
        ("the network ","netwrok","network",true),
        ("the project ","proejct","project",true),
        ("the cabinet ","cabniet","cabinet",true),
        ("the balance ","balnace","balance",true),
        ("the contact ","contcat","contact",true),
        ("the monitor ","montior","monitor",true),
        ("the battery ","battrey","battery",true),
        ("the client ","cliennt","client",true),
        ("the country ","counrty","country",true),
        ("the new ","configuraiton","configuration",true),
        ("the system ","documetnation","documentation",true),
        ("the muscle ","contracttions","contractions",true),
        ("the power ","transmisssion","transmission",true),
        ("the new ","adminstration","administration",true),
        ("the building ","reconstrucion","reconstruction",true),
        ("the process ","certifciation","certification",true),
        ("the final ","reconcilaiton","reconciliation",true),
        ("the machine ","calibraationn","calibration",true),
        ("the account ","authenticaion","authentication",true),
        ("the device ","compatibiltiy","compatibility",true),
        ("the machine ","maintennannce","maintenance",true),
        ("the exact ","specifciation","specification",true),
        ("the product ","availabillity","availability",true),
        ("the service ","notifcication","notification",true),
        ("the technical ","implemenation","implementation",true),
        ("the chemical ","concentratoin","concentration",true),
        ("the delivery ","distributtion","distribution",true),
        ("the economic ","inflationnary","inflationary",true),
        ("the project ","collaboratoin","collaboration",true),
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
            let board=KeyboardViewController(),doc=Hard12Proxy()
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
                        print("SYNAPSE_HARD12 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD12 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD12 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD12 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD12 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD12 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
