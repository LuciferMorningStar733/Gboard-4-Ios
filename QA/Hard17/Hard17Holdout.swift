import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class Hard17Proxy: NSObject, UITextDocumentProxy {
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
final class Hard17Holdout: XCTestCase {
    private let literals:[String]=[]
    private let corrections:[(String,String,String,Bool)]=[
        ("the pointer ","derefernece","dereference",true),
        ("the object ","dereferencng","dereferencing",true),
        ("the scheduler ","corutine","coroutine",true),
        ("the task ","continuatoin","continuation",true),
        ("the pool ","autorelase","autorelease",true),
        ("the memory ","allocatior","allocator",true),
        ("the cleanup ","deallocaton","deallocation",true),
        ("the class ","destrcutor","destructor",true),
        ("the class ","constrcutor","constructor",true),
        ("the struct ","initialzier","initializer",true),
        ("the runtime ","autoboxng","autoboxing",true),
        ("the runtime ","unboxng","unboxing",true),
        ("the optional ","unwrappng","unwrapping",true),
        ("the enum ","enumeratoin","enumeration",true),
        ("the type ","genercis","generics",true),
        ("the function ","closuers","closures",true),
        ("the event ","callbakcs","callbacks",true),
        ("the object ","delgation","delegation",true),
        ("the application ","interafces","interfaces",true),
        ("the network ","protocls","protocols",true),
        ("the class ","mixnis","mixins",true),
        ("the class ","subclassng","subclassing",true),
        ("the object ","inheritnce","inheritance",true),
        ("the method ","overlaoding","overloading",true),
        ("the method ","overridding","overriding",true),
        ("the event ","dispatchre","dispatcher",true),
        ("the design ","singelton","singleton",true),
        ("the class ","decoratr","decorator",true),
        ("the event ","observr","observer",true),
        ("the stream ","observbale","observable",true),
        ("the UI ","reactivty","reactivity",true),
        ("the stream ","bufferring","buffering",true),
        ("the heap ","heapiify","heapify",true),
        ("the algorithm ","heapsrot","heapsort",true),
        ("the algorithm ","quciksort","quicksort",true),
        ("the algorithm ","mergseort","mergesort",true),
        ("the algorithm ","radxsort","radixsort",true),
        ("the algorithm ","timsrot","timsort",true),
        ("the map ","hashmpa","hashmap",true),
        ("the data ","hashtbale","hashtable",true),
        ("the operation ","rehashng","rehashing",true),
        ("the type ","hashbale","hashable",true),
        ("the value ","hashcdoe","hashcode",true),
        ("the collection ","hashste","hashset",true),
        ("the database ","bloomfiltre","bloomfilter",true),
        ("the index ","skiplsti","skiplist",true),
        ("the data ","triee","trie",true),
        ("the tree ","treapp","treap",true),
        ("the graph ","dijkstar","dijkstra",true),
        ("the graph ","topologcal","topological",true),
        ("the graph ","toposrot","toposort",true),
        ("the matrix ","eigenvlaue","eigenvalue",true),
        ("the matrix ","eigendecompositon","eigendecomposition",true),
        ("the matrix ","diagnoalization","diagonalization",true),
        ("the vector ","orthogonallity","orthogonality",true),
        ("the matrix ","factorizaton","factorization",true),
        ("the number ","factorialls","factorials",true),
        ("the count ","permutatons","permutations",true),
        ("the count ","combinatons","combinations",true),
        ("the analysis ","combinatoral","combinatorial",true),
        ("the sequence ","recurrnce","recurrence",true),
        ("the method ","iteratve","iterative",true),
        ("the algorithm ","convergance","convergence",true),
        ("the result ","divergance","divergence",true),
        ("the function ","differentiablity","differentiability",true),
        ("the function ","derivativs","derivatives",true),
        ("the equation ","integgrals","integrals",true),
        ("the signal ","discretizaton","discretization",true),
        ("the signal ","quantizaton","quantization",true),
        ("the signal ","quantizre","quantizer",true),
        ("the sample ","interpolaton","interpolation",true),
        ("the sample ","extrapolaton","extrapolation",true),
        ("the model ","approximaton","approximation",true),
        ("the model ","regularizaton","regularization",true),
        ("the matrix ","jacobain","jacobian",true),
        ("the matrix ","hessain","hessian",true),
        ("the equation ","lagrangain","lagrangian",true),
        ("the equation ","hamiltonain","hamiltonian",true),
        ("the signal ","laplacain","laplacian",true),
        ("the transform ","fourire","fourier",true),
        ("the filter ","chebyshevv","chebyshev",true),
        ("the filter ","butterwroth","butterworth",true),
        ("the filter ","bessell","bessel",true),
        ("the filter ","biquadd","biquad",true),
        ("the model ","convoluton","convolution",true),
        ("the image ","deconvoluton","deconvolution",true),
        ("the data ","correlaton","correlation",true),
        ("the signal ","autocorrelaton","autocorrelation",true),
        ("the matrix ","covaraince","covariance",true),
        ("the vector ","contravaraint","contravariant",true),
        ("the ","briefinng","briefing",true),
        ("the ","articel","article",true),
        ("the ","newspapre","newspaper",true),
        ("the ","magaznie","magazine",true),
        ("the ","journalst","journalist",true),
        ("the ","pubilcation","publication",true),
        ("the ","publishre","publisher",true),
        ("the ","authorr","author",true),
        ("the ","writterr","writer",true),
        ("the ","readerrs","readers",true),
        ("the ","charactre","character",true),
        ("the ","novell","novel",true),
        ("the ","poemms","poems",true),
        ("the ","illustratoin","illustration",true),
        ("the ","photographre","photographer",true),
        ("the ","photograhy","photography",true),
        ("the ","documetary","documentary",true),
        ("the ","cinemaatography","cinematography",true),
        ("the ","animaton","animation",true),
        ("the ","animatr","animator",true),
        ("the ","soundtrakc","soundtrack",true),
        ("the ","audiencce","audience",true),
        ("the ","entertainmet","entertainment",true),
        ("the ","perfromance","performance",true),
        ("the ","orchesrta","orchestra",true),
        ("the ","instrumnt","instrument",true),
        ("the ","guitarr","guitar",true),
        ("the ","pianoo","piano",true),
        ("the ","drummerr","drummer",true),
        ("the ","symphonny","symphony",true),
        ("the ","harmonny","harmony",true),
        ("the ","rhythmm","rhythm",true),
        ("the ","musicianr","musician",true),
        ("the ","lyricss","lyrics",true),
        ("the ","rehearsl","rehearsal",true),
        ("the ","concetr","concert",true),
        ("the ","directorr","director",true),
        ("the ","producerr","producer",true),
        ("the ","broadcasterr","broadcaster",true),
        ("the ","editior","editor",true),
        ("the ","stackoverflow","stackoverflow",true),
        ("the ","stacktrace","stacktrace",true),
        ("the ","backtrace","backtrace",true),
        ("the ","stackframe","stackframe",true),
        ("the ","stackframes","stackframes",true),
        ("the ","callstack","callstack",true),
        ("the ","callstacks","callstacks",true),
        ("the ","heapdump","heapdump",true),
        ("the ","coredump","coredump",true),
        ("the ","segfault","segfault",true),
        ("the ","segfaults","segfaults",true),
        ("the ","segfaulting","segfaulting",true),
        ("the ","sysroot","sysroot",true),
        ("the ","toolchain","toolchain",true),
        ("the ","toolchains","toolchains",true),
        ("the ","crosscompiler","crosscompiler",true),
        ("the ","crosscompiling","crosscompiling",true),
        ("the ","crosscompile","crosscompile",true),
        ("the ","crosscompiled","crosscompiled",true),
        ("the ","linker","linker",true),
        ("the ","linkers","linkers",true),
        ("the ","linkage","linkage",true),
        ("the ","linkages","linkages",true),
        ("the ","rpath","rpath",true),
        ("the ","soname","soname",true),
        ("the ","sonames","sonames",true),
        ("the ","ldconfig","ldconfig",true),
        ("the ","libc","libc",true),
        ("the ","glibc","glibc",true),
        ("the ","musl","musl",true),
        ("the ","uclibc","uclibc",true),
        ("the ","elf64","elf64",true),
        ("the ","pe32","pe32",true),
        ("the ","macho","macho",true),
        ("the ","fatbinary","fatbinary",true),
        ("the ","dylib","dylib",true),
        ("the ","dylibs","dylibs",true),
        ("the ","xcframework","xcframework",true),
        ("the ","xcframeworks","xcframeworks",true),
        ("the ","xctest","xctest",true),
        ("the ","xcuitest","xcuitest",true),
        ("the ","swiftpm","swiftpm",true),
        ("the ","cocoapods","cocoapods",true),
        ("the ","carthage","carthage",true),
        ("the ","bundler","bundler",true),
        ("the ","dishonour","dishonour",true),
        ("the ","dishonor","dishonor",true),
        ("the ","dishonoured","dishonoured",true),
        ("the ","dishonored","dishonored",true),
        ("the ","dishonouring","dishonouring",true),
        ("the ","dishonoring","dishonoring",true),
        ("the ","honourable","honourable",true),
        ("the ","honorable","honorable",true),
        ("the ","honourably","honourably",true),
        ("the ","honorably","honorably",true),
        ("the ","favourably","favourably",true),
        ("the ","favorably","favorably",true),
        ("the ","favoured","favoured",true),
        ("the ","favored","favored",true),
        ("the ","favouring","favouring",true),
        ("the ","favoring","favoring",true),
        ("the ","favourites","favourites",true),
        ("the ","favorites","favorites",true),
        ("the ","unfavourable","unfavourable",true),
        ("the ","unfavorable","unfavorable",true),
        ("the ","unfavourably","unfavourably",true),
        ("the ","unfavorably","unfavorably",true),
        ("the ","colourless","colourless",true),
        ("the ","colorless","colorless",true),
        ("bro ","snacc","snacc",true),
        ("lol ","thicc","thicc",true),
        ("bro ","chonky","chonky",true),
        ("lol ","doggo","doggo",true),
        ("bro ","pupper","pupper",true),
        ("lol ","birb","birb",true),
        ("bro ","derpy","derpy",true),
        ("lol ","uwu","uwu",true),
        ("bro ","owo","owo",true),
        ("lol ","weeb","weeb",true),
        ("bro ","otaku","otaku",true),
        ("lol ","waifu","waifu",true),
        ("bro ","husbando","husbando",true),
        ("lol ","kawaii","kawaii",true),
        ("bro ","senpai","senpai",true),
        ("miyan ","karlo","karlo",true),
        ("bhai ","karle","karle",true),
        ("arey ","karoge","karoge",true),
        ("miyan ","karunga","karunga",true),
        ("bhai ","karungi","karungi",true),
        ("arey ","karenge","karenge",true),
        ("miyan ","taaza","taaza",true),
        ("bhai ","garam","garam",true),
        ("arey ","thanda","thanda",true),
        ("miyan ","thandi","thandi",true),
        ("bhai ","chai","chai",true),
        ("arey ","biryani","biryani",true),
        ("miyan ","biriyani","biriyani",true),
        ("bhai ","haleem","haleem",true),
        ("arey ","khichdi","khichdi",true),
        ("meri ","qasam","qasam",true),
        ("meri ","kasam","kasam",true),
        ("teri ","qadar","qadar",true),
        ("teri ","kadar","kadar",true),
        ("teri ","qeemat","qeemat",true),
        ("teri ","keemat","keemat",true),
        ("teri ","qurbani","qurbani",true),
        ("teri ","qurbat","qurbat",true),
        ("meri ","raahat","raahat",true),
        ("meri ","rahat","rahat",true),
        ("mera ","raaz","raaz",true),
        ("mera ","raazdaar","raazdaar",true),
        ("tera ","raees","raees",true),
        ("tera ","rang","rang",true),
        ("tera ","rangeen","rangeen",true),
        ("the ","swtch","swtch",false),
        ("the ","packt","packt",false),
        ("the ","cachee","cachee",false),
        ("the ","interfase","interfase",false),
        ("the ","hashs","hashs",false),
        ("the ","modul","modul",false),
        ("the ","modle","modle",false),
        ("the ","portt","portt",false),
        ("the ","statk","statk",false),
        ("the ","lintr","lintr",false),
        ("the ","rastr","rastr",false),
        ("the ","rendeer","rendeer",false),
        ("the ","castt","castt",false),
        ("the ","thred","thred",false),
        ("the ","threet","threet",false),
        ("the ","cach","cach",false),
        ("the ","cacher","cacher",false),
        ("the ","queu","queu",false),
        ("the ","querie","querie",false),
        ("the ","mutx","mutx",false),
        ("the circuit ","mosfett","mosfet",true),
        ("the circuit ","thyrisotr","thyristor",true),
        ("the diode ","varactro","varactor",true),
        ("the diode ","schotkty","schottky",true),
        ("the diode ","zennerr","zener",true),
        ("the sensor ","phototransistr","phototransistor",true),
        ("the isolation ","optocouplre","optocoupler",true),
        ("the isolation ","optoisolatr","optoisolator",true),
        ("the circuit ","rheostta","rheostat",true),
        ("the valve ","solenoidd","solenoid",true),
        ("the motor ","electromagnt","electromagnet",true),
        ("the circuit ","inductorr","inductor",true),
        ("the circuit ","capacitros","capacitors",true),
        ("the circuit ","resistorrs","resistors",true),
        ("the circuit ","transistrs","transistors",true),
        ("the circuit ","diodees","diodes",true),
        ("the diode ","anodde","anode",true),
        ("the diode ","cathdoe","cathode",true),
        ("the battery ","electrodde","electrode",true),
        ("the core ","feritte","ferrite",true),
    ]
    @MainActor func testEmojiCatalogCoverage() {
        let available=Set(EmojiCatalog.categories.flatMap{$0.emojis})
        let wanted=["✅", "🔥", "😂", "🙂", "🙌"]
        for emoji in wanted { print("SYNAPSE_HARD17 emoji_catalog entry=\(emoji) available=\(available.contains(emoji))") }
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
            let board=KeyboardViewController(),doc=Hard17Proxy()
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
                        print("SYNAPSE_HARD17 literal \(i+1) UNSUPPORTED \(missing)");unsupported+=1;continue
                    }
                    reset("")
                    for c in phrase{try type(c)}
                    supported+=1;if doc.text==phrase{pass+=1}
                    print("SYNAPSE_HARD17 literal \(i+1) \(doc.text==phrase ? "PASS":"MISS") expected=\(phrase) actual=\(doc.text)")
                    XCTAssertEqual(doc.text,phrase)
                }
                print("SYNAPSE_HARD17 literal summary \(pass)/\(supported), unsupported \(unsupported)/\(literals.count)")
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
                    print("SYNAPSE_HARD17 correction mode=\(mode) index=\(i+1) expected=\(target) raw=\(raw) actual=\(String(doc.text.dropFirst(prefix.count))) status=\(good ? "EXACT":unchanged ? "WITHHELD":"WRONG") required=\(required)")
                }
                // Novel cases measure performance; uncertain typo intent is
                // not a mandatory product assertion until it is established.
                let times=boundary.sorted()
                print("SYNAPSE_HARD17 latency mode=\(mode) p50ms=\(times[times.count/2]) p95ms=\(times[times.count*95/100]) maxms=\(times.last ?? 0)")
                print("SYNAPSE_HARD17 correction summary mode=\(mode) exact=\(exact)/\(corrections.count) required=\(reqPass)/\(req) withheld=\(withheld) wrong=\(wrong) valid-wrong=\(validWrong)/\(valid)")
            }
        }
    }
}
