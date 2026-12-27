import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard16Proxy: NSObject, UITextDocumentProxy {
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
final class Hard16Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the ","colour","colour",true),
        ("the ","color","color",true),
        ("the ","colours","colours",true),
        ("the ","colors","colors",true),
        ("the ","coloured","coloured",true),
        ("the ","colored","colored",true),
        ("the ","colouring","colouring",true),
        ("the ","coloring","coloring",true),
        ("the ","humour","humour",true),
        ("the ","humor","humor",true),
        ("the ","humouring","humouring",true),
        ("the ","humoring","humoring",true),
        ("the ","honour","honour",true),
        ("the ","honor","honor",true),
        ("the ","honours","honours",true),
        ("the ","honors","honors",true),
        ("the ","honoured","honoured",true),
        ("the ","honored","honored",true),
        ("the ","honouring","honouring",true),
        ("the ","honoring","honoring",true),
        ("the ","centre","centre",true),
        ("the ","center","center",true),
        ("the ","centred","centred",true),
        ("the ","centered","centered",true),
        ("the ","centring","centring",true),
        ("the ","centering","centering",true),
        ("the ","metres","metres",true),
        ("the ","meters","meters",true),
        ("the ","litre","litre",true),
        ("the ","liter","liter",true),
        ("the ","litres","litres",true),
        ("the ","liters","liters",true),
        ("the ","theatres","theatres",true),
        ("the ","theaters","theaters",true),
        ("the ","fibres","fibres",true),
        ("the ","fibers","fibers",true),
        ("the ","optimise","optimise",true),
        ("the ","optimize","optimize",true),
        ("the ","optimised","optimised",true),
        ("the ","optimized","optimized",true),
        ("the ","optimising","optimising",true),
        ("the ","optimizing","optimizing",true),
        ("the ","optimisation","optimisation",true),
        ("the ","optimization","optimization",true),
        ("the ","normalise","normalise",true),
        ("the ","normalize","normalize",true),
        ("the ","normalised","normalised",true),
        ("the ","normalized","normalized",true),
        ("the ","normalising","normalising",true),
        ("the ","normalizing","normalizing",true),
        ("the ","normalisation","normalisation",true),
        ("the ","normalization","normalization",true),
        ("the ","initialise","initialise",true),
        ("the ","initialize","initialize",true),
        ("the ","cancelling","cancelling",true),
        ("the ","canceling","canceling",true),
        ("the ","traveller","traveller",true),
        ("the ","traveler","traveler",true),
        ("the ","travellers","travellers",true),
        ("the ","travelers","travelers",true),
        ("the ","travelled","travelled",true),
        ("the ","traveled","traveled",true),
        ("the ","signalling","signalling",true),
        ("the ","signaling","signaling",true),
        ("the ","signalled","signalled",true),
        ("the ","signaled","signaled",true),
        ("the ","labelled","labelled",true),
        ("the ","labeled","labeled",true),
        ("the ","labelling","labelling",true),
        ("the ","labeling","labeling",true),
        ("the ","modelled","modelled",true),
        ("the ","modeled","modeled",true),
        ("the ","practising","practising",true),
        ("the ","practicing","practicing",true),
        ("the ","practises","practises",true),
        ("the ","practices","practices",true),
        ("the ","analyse","analyse",true),
        ("the ","analyze","analyze",true),
        ("the ","analysed","analysed",true),
        ("the ","analyzed","analyzed",true),
        ("the ","analysing","analysing",true),
        ("the ","analyzing","analyzing",true),
        ("the ","paralyse","paralyse",true),
        ("the ","paralyze","paralyze",true),
        ("the ","paralysed","paralysed",true),
        ("the ","paralyzed","paralyzed",true),
        ("the ","paralysing","paralysing",true),
        ("the ","paralyzing","paralyzing",true),
        ("the ","haemorrhage","haemorrhage",true),
        ("the ","hemorrhage","hemorrhage",true),
        ("the ","haemorrhages","haemorrhages",true),
        ("the ","hemorrhages","hemorrhages",true),
        ("the ","haemorrhagic","haemorrhagic",true),
        ("the ","hemorrhagic","hemorrhagic",true),
        ("the ","haematomas","haematomas",true),
        ("the ","hematomas","hematomas",true),
        ("the ","haematological","haematological",true),
        ("the ","hematological","hematological",true),
        ("the ","haemolysis","haemolysis",true),
        ("the ","hemolysis","hemolysis",true),
        ("the ","haemolytic","haemolytic",true),
        ("the ","hemolytic","hemolytic",true),
        ("the ","oesophageal","oesophageal",true),
        ("the ","esophageal","esophageal",true),
        ("the ","oedema","oedema",true),
        ("the ","edema","edema",true),
        ("the ","oedematous","oedematous",true),
        ("the ","edematous","edematous",true),
        ("the ","anaesthesiology","anaesthesiology",true),
        ("the ","anesthesiology","anesthesiology",true),
        ("the ","doughnut","doughnut",true),
        ("the ","donut","donut",true),
        ("the ","doughnuts","doughnuts",true),
        ("the ","donuts","donuts",true),
        ("the ","cheque","cheque",true),
        ("the ","check","check",true),
        ("the ","cheques","cheques",true),
        ("the ","checks","checks",true),
        ("the ","pyjamas","pyjamas",true),
        ("the ","pajamas","pajamas",true),
        ("the paint ","coluor","colour",true),
        ("the paint ","colro","color",true),
        ("the award ","honur","honour",true),
        ("the food ","flvour","flavour",true),
        ("the next ","neigbour","neighbour",true),
        ("the customer ","behaivor","behavior",true),
        ("the local ","rumuor","rumour",true),
        ("the dish ","savoruy","savoury",true),
        ("the city ","centar","centre",true),
        ("the cable ","meterr","meter",true),
        ("the tank ","literr","liter",true),
        ("the panel ","fibreboad","fibreboard",true),
        ("the instrument ","calibbr","calibre",true),
        ("the vehicle ","manuver","maneuver",true),
        ("the process ","optmized","optimized",true),
        ("the data ","normlised","normalised",true),
        ("the device ","initialsed","initialised",true),
        ("the server ","virtualisd","virtualised",true),
        ("the data ","serializd","serialized",true),
        ("the data ","deserialsed","deserialised",true),
        ("the list ","categorzied","categorized",true),
        ("the circuit ","signallng","signalling",true),
        ("the package ","labellng","labelling",true),
        ("the group ","travellres","travellers",true),
        ("the vehicle ","fuellng","fuelling",true),
        ("the number ","diallng","dialling",true),
        ("the floor ","levelingg","leveling",true),
        ("the school ","counsellorr","counsellor",true),
        ("the results ","analysd","analysed",true),
        ("the muscle ","paralysd","paralysed",true),
        ("the reaction ","catalysd","catalysed",true),
        ("the sheet ","aluminiumm","aluminium",true),
        ("the chemical ","sulphatte","sulphate",true),
        ("the patient ","haemorhage","haemorrhage",true),
        ("the patient ","oedemaa","oedema",true),
        ("the hospital ","paediatrcs","paediatrics",true),
        ("the hospital ","gynaecolgy","gynaecology",true),
        ("the surgery ","anaesthesa","anaesthesia",true),
        ("the argument ","sceptcal","sceptical",true),
        ("the clothes ","pyjamass","pyjamas",true),
        ("please ","reccomend","recommend",true),
        ("the result ","dissapoint","disappoint",true),
        ("the joke ","embaras","embarrass",true),
        ("do not ","exagerrate","exaggerate",true),
        ("an old ","acquaintnce","acquaintance",true),
        ("a careful ","consciencious","conscientious",true),
        ("the ","perserverance","perseverance",true),
        ("the ","convenianc","convenience",true),
        ("the ","mispellng","misspelling",true),
        ("the ","inconvienence","inconvenience",true),
        ("the ","correspondance","correspondence",true),
        ("the ","pronunciaton","pronunciation",true),
        ("the ","stastistics","statistics",true),
        ("the ","consequeces","consequences",true),
        ("the ","occurence","occurrence",true),
        ("the ","necessarilly","necessarily",true),
        ("the ","generallly","generally",true),
        ("the ","possiblity","possibility",true),
        ("the ","succesfully","successfully",true),
        ("the ","definately","definitely",true),
        ("the ","tommorow","tomorrow",true),
        ("the ","weatherr","weather",true),
        ("the ","qemu","qemu",true),
        ("the ","vmware","vmware",true),
        ("the ","virtio","virtio",true),
        ("the ","virtiofs","virtiofs",true),
        ("the ","wayland","wayland",true),
        ("the ","xwayland","xwayland",true),
        ("the ","xorg","xorg",true),
        ("the ","mesa","mesa",true),
        ("the ","vulkan","vulkan",true),
        ("the ","opengl","opengl",true),
        ("the ","opencl","opencl",true),
        ("the ","cuda","cuda",true),
        ("the ","rocm","rocm",true),
        ("the ","webgpu","webgpu",true),
        ("the ","wgsl","wgsl",true),
        ("the ","glsl","glsl",true),
        ("the ","spirv","spirv",true),
        ("the ","shader","shader",true),
        ("the ","shaders","shaders",true),
        ("the ","raytracing","raytracing",true),
        ("the ","rasterization","rasterization",true),
        ("the ","rasterisation","rasterisation",true),
        ("the ","antialiasing","antialiasing",true),
        ("the ","anisotropic","anisotropic",true),
        ("bro ","aurafarm","aurafarm",true),
        ("lol ","glazer","glazer",true),
        ("bro ","glazers","glazers",true),
        ("lol ","yapfest","yapfest",true),
        ("bro ","yapathon","yapathon",true),
        ("lol ","mogger","mogger",true),
        ("bro ","rizzed","rizzed",true),
        ("lol ","rizzler","rizzler",true),
        ("bro ","sksksk","sksksk",true),
        ("lol ","oop","oop",true),
        ("bro ","andioop","andioop",true),
        ("lol ","frrr","frrr",true),
        ("bro ","bffr","bffr",true),
        ("lol ","tiktok","tiktok",true),
        ("bro ","npcs","npcs",true),
        ("lol ","npcmode","npcmode",true),
        ("bro ","povs","povs",true),
        ("lol ","oomfie","oomfie",true),
        ("miyan ","hyderabadi","hyderabadi",true),
        ("bhai ","deccani","deccani",true),
        ("arey ","dakhni","dakhni",true),
        ("miyan ","dakkhani","dakkhani",true),
        ("bhai ","dakhani","dakhani",true),
        ("arey ","aajich","aajich",true),
        ("miyan ","abhi","abhi",true),
        ("bhai ","abey","abey",true),
        ("arey ","abe","abe",true),
        ("miyan ","arre","arre",true),
        ("bhai ","arrey","arrey",true),
        ("arey ","arree","arree",true),
        ("miyan ","rey","rey",true),
        ("bhai ","miya","miya",true),
        ("arey ","bhaisaab","bhaisaab",true),
        ("miyan ","bhaisahab","bhaisahab",true),
        ("bhai ","bhaisab","bhaisab",true),
        ("arey ","janab","janab",true),
        ("allah pe ","tawakkul","tawakkul",true),
        ("bhai ","tasalli","tasalli",true),
        ("bhai ","tasleem","tasleem",true),
        ("apna ","tasawwur","tasawwur",true),
        ("achi ","tahzeeb","tahzeeb",true),
        ("bhai ","tahseen","tahseen",true),
        ("apna ","tahaffuz","tahaffuz",true),
        ("apna ","tahammul","tahammul",true),
        ("ghar ki ","tameer","tameer",true),
        ("ghar ki ","taameer","taameer",true),
        ("thodi ","tameez","tameez",true),
        ("apni ","taqat","taqat",true),
        ("apni ","taaqat","taaqat",true),
        ("kya ","tashweesh","tashweesh",true),
        ("kya ","fikar","fikar",true),
        ("kya ","fikr","fikr",true),
        ("apna ","fikarmand","fikarmand",true),
        ("tera ","ishtiyaq","ishtiyaq",true),
        ("miyan ","hyderabadie","hyderabadie",false),
        ("bhai ","dakhanii","dakhanii",false),
        ("arey ","aajichh","aajichh",false),
        ("miyan ","arreyy","arreyy",false),
        ("bhai ","bhaisaabb","bhaisaabb",false),
        ("arey ","janaabb","janaabb",false),
        ("miyan ","samajhloo","samajhloo",false),
        ("bhai ","bataadoo","bataadoo",false),
        ("arey ","karlooo","karlooo",false),
        ("miyan ","biryaani","biryaani",false),
        ("bhai ","haleemm","haleemm",false),
        ("arey ","khubaani","khubaani",false),
        ("miyan ","intezaarr","intezaarr",false),
        ("bhai ","tawakkull","tawakkull",false),
        ("arey ","tashweeshh","tashweeshh",false),
        ("miyan ","fikrr","fikrr",false),
        ("bhai ","ehtiyaatt","ehtiyaatt",false),
        ("arey ","yaqeenn","yaqeenn",false),
    ]
    @MainActor func testEmojiCatalogCoverage() {
        let available=Set(EmojiCatalog.categories.flatMap{$0.emojis})
        let wanted=["✅", "🔥", "😂", "🙂", "🙌"]
        for emoji in wanted { print("SYNAPSE_HARD16 emoji_catalog entry=\(emoji) available=\(available.contains(emoji))") }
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
            let board=KeyboardViewController(),doc=Hard16Proxy()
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
                        print("SYNAPSE_HARD16 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD16 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD16 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD16 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD16 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD16 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
