import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class OrthographicProxy: NSObject, UITextDocumentProxy {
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
final class OrthographicHoldout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","acheivement","achievement",true),
        ("quite ","beleivable","believable",true),
        ("the ","perseverence","perseverance",true),
        ("an ","independant","independent",true),
        ("the ","referance","reference",true),
        ("my ","preferance","preference",true),
        ("its ","existance","existence",true),
        ("our ","experiance","experience",true),
        ("a ","concievable","conceivable",true),
        ("the ","recievable","receivable",true),
        ("it is ","conceivible","conceivable",true),
        ("the ","buisness","business",true),
        ("our ","collegue","colleague",true),
        ("a ","theoritical","theoretical",true),
        ("a ","misterious","mysterious",true),
        ("their ","intelligance","intelligence",true),
        ("please reply ","immedietely","immediately",true),
        ("the ","probablity","probability",true),
        ("check ","availibility","availability",true),
        ("a ","dependible","dependable",true),
        ("that is ","unbeleivable","unbelievable",true),
        ("a ","guarentee","guarantee",true),
        ("the ","privilage","privilege",true),
        ("a ","relevent","relevant",true),
        ("the ","signifacant","significant",true),
        ("we will ","accelarate","accelerate",true),
        ("the ","consistant","consistent",true),
        ("its ","resiliance","resilience",true),
        ("a ","perminent","permanent",true),
        ("an ","authantic","authentic",true),
        ("the ","charactar","character",true),
        ("the ","managament","management",true),
        ("the ","invastment","investment",true),
        ("the ","accumelation","accumulation",true),
        ("their ","contrubution","contribution",true),
        ("the ","appropreate","appropriate",true),
        ("the ","architacture","architecture",true),
        ("a ","perameter","parameter",true),
        ("the ","transeaction","transaction",true),
        ("please ","investegate","investigate",true),
        ("better ","visability","visibility",true),
        ("a ","tradetional","traditional",true),
        ("a ","satisfactary","satisfactory",true),
        ("quite ","inconvienent","inconvenient",true),
        ("the ","preservetion","preservation",true),
        ("very ","predectable","predictable",true),
        ("the ","validetion","validation",true),
        ("the ","evaluetion","evaluation",true),
        ("the ","computetion","computation",true),
        ("a ","compateble","compatible",true),
        ("the ","resolutian","resolution",true),
        ("a ","conversetion","conversation",true),
        ("the ","constructian","construction",true),
        ("the ","interfice","interface",true),
        ("the ","compliment","compliment",true),
        ("the ","complement","complement",true),
        ("a ","discrete","discrete",true),
        ("be ","discreet","discreet",true),
        ("the ","licence","licence",true),
        ("the ","license","license",true),
        ("the ","practice","practice",true),
        ("please ","practise","practise",true),
        ("an ","independent","independent",true),
        ("the ","dependant","dependant",true),
        ("an ","affective","affective",true),
        ("the ","effective","effective",true),
        ("an ","eminent","eminent",true),
        ("an ","imminent","imminent",true),
        ("the ","fibre","fibre",true),
        ("the ","fiber","fiber",true),
        ("a ","metre","metre",true),
        ("a ","meter","meter",true),
        ("a ","programme","programme",true),
        ("the ","program","program",true),
        ("the ","deceivable","deceivable",true),
        ("all ","receivable","receivable",true),
        ("a ","permutable","permutable",true),
        ("the ","kubernetes","kubernetes",true),
        ("the ","postgresql","postgresql",true),
        ("the ","typescript","typescript",true),
        ("the ","libreoffice","libreoffice",true),
        ("project ","zylorin","zylorin",true),
        ("team ","aarvish","aarvish",true),
        ("label ","novarix","novarix",true),
        ("bhai ","samjhana","samjhana",true),
        ("kal ","dekhte","dekhte",true),
        ("yeh ","chhodna","chhodna",true),
        ("arre ","karo","karo",true),
        ("","smh","smh",true),
        ("","ikr","ikr",true),
        ("the ","descrete","discrete",false),
        ("a ","complament","complement",false),
        ("the ","licance","licence",false),
        ("the ","councelor","counsellor",false),
        ("an ","optimazation","optimisation",false),
        ("the ","orginisation","organisation",false),
        ("a ","imminance","imminence",false),
        ("qa@","perameter","perameter",true),
        ("item_","validetion","validetion",true)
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
            let board=KeyboardViewController(),doc=OrthographicProxy()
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
                        print("SYNAPSE_ORTHO literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_ORTHO literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_ORTHO literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_ORTHO correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_ORTHO latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_ORTHO correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
