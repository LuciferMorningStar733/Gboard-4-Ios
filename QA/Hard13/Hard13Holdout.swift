import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard13Proxy: NSObject, UITextDocumentProxy {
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
final class Hard13Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","haematopoietic","haematopoietic",true),
        ("the ","cardiomyopathy","cardiomyopathy",true),
        ("the ","cardiovascular","cardiovascular",true),
        ("the ","unconventional","unconventional",true),
        ("the ","multithreading","multithreading",true),
        ("the ","infrastructure","infrastructure",true),
        ("the ","standardisation","standardisation",true),
        ("the ","standardization","standardization",true),
        ("the ","electrochemical","electrochemical",true),
        ("the ","electrophoresis","electrophoresis",true),
        ("the ","microbiological","microbiological",true),
        ("the ","neuropsychology","neuropsychology",true),
        ("the ","characterisation","characterisation",true),
        ("the ","characterization","characterization",true),
        ("the ","decentralisation","decentralisation",true),
        ("the ","decentralization","decentralization",true),
        ("the ","electromagnetism","electromagnetism",true),
        ("the ","microelectronics","microelectronics",true),
        ("the ","industrialisation","industrialisation",true),
        ("the ","industrialization","industrialization",true),
        ("the ","commercialisation","commercialisation",true),
        ("the ","commercialization","commercialization",true),
        ("the ","individualisation","individualisation",true),
        ("the ","individualization","individualization",true),
        ("the ","overgeneralisation","overgeneralisation",true),
        ("the ","overgeneralization","overgeneralization",true),
        ("the ","electroluminescent","electroluminescent",true),
        ("the ","spectrophotometric","spectrophotometric",true),
        ("the ","microencapsulation","microencapsulation",true),
        ("the ","neurophysiological","neurophysiological",true),
        ("the ","recontextualisation","recontextualisation",true),
        ("the ","recontextualization","recontextualization",true),
        ("the ","professionalisation","professionalisation",true),
        ("the ","professionalization","professionalization",true),
        ("the ","otorhinolaryngology","otorhinolaryngology",true),
        ("the ","counterintelligence","counterintelligence",true),
        ("the ","internationalisation","internationalisation",true),
        ("the ","internationalization","internationalization",true),
        ("the ","institutionalisation","institutionalisation",true),
        ("the ","institutionalization","institutionalization",true),
        ("the ","compartmentalisation","compartmentalisation",true),
        ("the ","compartmentalization","compartmentalization",true),
        ("the mental ","neuropsycholgy","neuropsychology",true),
        ("the biological ","pathophysiolgy","pathophysiology",true),
        ("the surgery ","cholecystectmy","cholecystectomy",true),
        ("the matter ","inconsequental","inconsequential",true),
        ("the device ","multifunctonal","multifunctional",true),
        ("the conditions ","irreversibilty","irreversibility",true),
        ("the process ","standardisaiton","standardisation",true),
        ("the systemic ","decentralizaton","decentralization",true),
        ("the chemical ","electrophoreiss","electrophoresis",true),
        ("the medical ","gastroenterolgy","gastroenterology",true),
        ("the brain ","neurotransmiter","neurotransmitter",true),
        ("the patient ","immunodeficieny","immunodeficiency",true),
        ("the corporate ","characterisaiton","characterisation",true),
        ("the code ","characterizaiton","characterization",true),
        ("the market ","commercialisaion","commercialisation",true),
        ("the electrical ","electromagnetims","electromagnetism",true),
        ("the engineering ","microfabricatoin","microfabrication",true),
        ("the blood ","microcirculaiton","microcirculation",true),
        ("the business ","industrialisatoin","industrialisation",true),
        ("the laboratory ","spectrophotmoeter","spectrophotometer",true),
        ("the therapy ","psychotherapeuitc","psychotherapeutic",true),
        ("the flight ","intercontinentall","intercontinental",true),
        ("the legal ","extraterritorrial","extraterritorial",true),
        ("the legal ","unconstitutionnal","unconstitutional",true),
        ("the medical ","electrocardiograpm","electrocardiogram",true),
        ("the component ","electromechanicall","electromechanical",true),
        ("the microchip ","microarchitecturre","microarchitecture",true),
        ("the assay ","immunofluorescense","immunofluorescence",true),
        ("the academic ","interdisciplinarry","interdisciplinary",true),
        ("the family ","intergenerationnal","intergenerational",true),
        ("the system ","internationalizaion","internationalization",true),
        ("the political ","institutionalizaton","institutionalization",true),
        ("the neurological ","electroencephalgram","electroencephalogram",true),
        ("the tissue ","immunohistochemstry","immunohistochemistry",true),
        ("the ","programme","programme",true),
        ("the ","fibre","fibre",true),
        ("the ","axle","axle",true),
        ("the ","quartz","quartz",true),
        ("the ","quench","quench",true),
        ("the ","bursar","bursar",true),
        ("the ","fibrin","fibrin",true),
        ("the ","cortisol","cortisol",true),
        ("the ","diaspora","diaspora",true),
        ("the ","amperage","amperage",true),
        ("the ","photonics","photonics",true),
        ("the ","coalescence","coalescence",true),
        ("the ","orthogonal","orthogonal",true),
        ("the ","heuristics","heuristics",true),
        ("the ","xenobiotic","xenobiotic",true),
        ("the ","xhtml","xhtml",true),
        ("the ","protobuf","protobuf",true),
        ("the ","rx_451","rx_451",true),
        ("the ","v8alpha","v8alpha",true),
        ("team ","narevick","narevick",true),
        ("client ","vorlenn","vorlenn",true),
        ("bhai ","sach","sach",true),
        ("haan ","zaroor","zaroor",true),
        ("kal ","aayenge","aayenge",true),
        ("yaar ","acha","acha",true),
        ("bro ","wbu","wbu",true),
        ("the ","pwm","pwm",true),
        ("the ","dc12","dc12",true),
        ("the ","ip44","ip44",true),
        ("the ","sku_013","sku_013",true),
        ("the ","finsih","finish",true),
        ("please ","wriet","write",true),
        ("the ","procesor","processor",true),
        ("the ","succeess","success",true),
        ("the ","confrim","confirm",true),
        ("the ","delivrey","delivery",true),
        ("the ","moniter","monitor",true),
        ("the ","packege","package",true),
        ("the ","chenge","change",true),
        ("the ","settng","setting",true),
        ("the ","chagrer","charger",true),
        ("the ","cablee","cable",true),
        ("the ","qeustion","question",true),
        ("the ","probelm","problem",true),
        ("the ","speekar","speaker",true),
        ("the ","apllication","application",true),
        ("the ","identifer","identifier",true),
        ("the ","finallize","finalize",true),
        ("the ","survery","survey",true),
        ("the ","tehcnical","technical",true),
        ("the ","lense","lense",false),
        ("the ","enrol","enrol",false),
        ("the ","princpal","princpal",false),
        ("the ","compleat","compleat",false),
        ("the ","metre","metre",false),
        ("the ","counsl","counsl",false),
        ("the ","orgnise","orgnise",false),
        ("the ","paralel","paralel",false),
        ("the ","relevent","relevent",false),
        ("the ","strage","strage",false),
        ("the professional standards ","professionalizaiton","professionalization",true),
        ("the text ","recontextualizatoin","recontextualization",true),
        ("the business ","internationalizatoin","internationalization",true),
        ("the political ","institutionalizatoin","institutionalization",true),
        ("the system ","compartmentalizaiton","compartmentalization",true),
        ("the cell ","compartmentalisaiton","compartmentalisation",true),
        ("the neurological ","electroencephalogrma","electroencephalogram",true),
        ("the laboratory ","immunohistochemsitry","immunohistochemistry",true),
        ("the ","orthonormal","orthonormal",true),
        ("the ","heterogeneous","heterogeneous",true),
        ("the ","combinatorics","combinatorics",true),
        ("the ","magnetometer","magnetometer",true),
        ("the ","permittivity","permittivity",true),
        ("the ","electrolyte","electrolyte",true),
        ("the ","interpolator","interpolator",true),
        ("the ","oscilloscope","oscilloscope",true),
        ("the ","recursion","recursion",true),
        ("the ","multimeter","multimeter",true),
        ("the ","goblet","goblet",true),
        ("the ","electrolytic","electrolytic",true),
        ("the ","hybridisation","hybridisation",true),
        ("the ","hybridization","hybridization",true),
        ("the ","anaesthetic","anaesthetic",true),
        ("the ","anesthetic","anesthetic",true),
        ("the ","kWh","kWh",true),
        ("the ","bms_008","bms_008",true),
        ("the ","16a_3p","16a_3p",true),
        ("the ","ip44_7","ip44_7",true),
        ("the ","samajhna","samajhna",true),
        ("yaar ","chalte","chalte",true),
        ("haan ","inshallah","inshallah",true),
        ("the ","firqah","firqah",true),
        ("the ","maafik","maafik",true),
        ("kal ","zaroori","zaroori",true),
        ("the ","khairiyat","khairiyat",true),
        ("the ","shukriya","shukriya",true),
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
            let board=KeyboardViewController(),doc=Hard13Proxy()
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
                        print("SYNAPSE_HARD13 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD13 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD13 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD13 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD13 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD13 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
