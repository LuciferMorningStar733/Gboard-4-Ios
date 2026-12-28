import XCTest
import UIKit
@testable import GlassBoard

@MainActor private final class CaseParityDocument: NSObject, UITextDocumentProxy {
    var text=""
    var documentIdentifier=UUID()
    var documentContextBeforeInput:String? {text}
    var documentContextAfterInput:String? {""}
    var selectedText:String? {nil}
    var documentInputMode:UITextInputMode? {nil}
    var hasText:Bool {!text.isEmpty}
    var returnKeyType:UIReturnKeyType = .default
    var autocapitalizationType:UITextAutocapitalizationType = .sentences
    func insertText(_ value:String) {text+=value}
    func deleteBackward() {if !text.isEmpty {text.removeLast()}}
    func adjustTextPosition(byCharacterOffset offset:Int) {}
    func setMarkedText(_ markedText:String, selectedRange:NSRange) {}
    func unmarkText() {}
}

final class CaseAndSeedParityTests: XCTestCase {
    private struct Row {
        let prefix:String
        let raw:String
        let points:[(Double,Double)]
    }
    // Previous independent valid-spelling replay: a separate text-only
    // boundary guesses another word, while the real contact path abstains.
    private let literals:[Row] = [
        Row(prefix:"talk about",raw:"childline",points:[(0.388307,0.742437),(0.584907,0.542689),(0.714121,0.376757),(0.934790,0.547408),(0.279396,0.545835),(0.891145,0.557631),(0.722123,0.438883),(0.673450,0.729068),(0.227486,0.426301)]),
        Row(prefix:"a new",raw:"electrolyse",points:[(0.240579,0.390913),(0.904239,0.592233),(0.236215,0.354738),(0.413039,0.741650),(0.434070,0.402709),(0.334415,0.390913),(0.845055,0.434165),(0.885326,0.569427),(0.506083,0.420010),(0.187742,0.602456),(0.262401,0.483709)]),
        Row(prefix:"the",raw:"picturise",points:[(0.953439,0.348447),(0.759221,0.430233),(0.401400,0.729068),(0.407156,0.431806),(0.679206,0.434165),(0.370785,0.392485),(0.759221,0.429447),(0.196471,0.596165),(0.213665,0.387767)])
    ]
    @MainActor private func setup() throws -> (String,UserDefaults,CaseParityDocument,KeyboardViewController,[KeySpec]) {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        let profile=LocalProfile(defaults)
        profile.value.correct=true;profile.value.learn=false
        profile.value.options.capitalize=true;profile.value.options.mixed=true
        profile.value.options.adapt=false;profile.value.options.period=false
        let doc=CaseParityDocument(),board=KeyboardViewController()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
        let keys=LayoutSpec.loadBundled().keys(for:.letters)
        return (suite,defaults,doc,board,keys)
    }
    @MainActor private func type(_ raw:String, points:[(Double,Double)], board:KeyboardViewController, keys:[KeySpec], manualFirst:Bool=false, manualAt:Int?=nil)throws {
        let canvas=board.testCanvas
        XCTAssertTrue(points.isEmpty || points.count==raw.count)
        canvas.shiftState=manualFirst ? 1 : 0
        for (i,ch) in raw.enumerated() {
            if i==manualAt {canvas.shiftState=1}
            let key=try XCTUnwrap(keys.first{$0.id=="char_"+String(ch)})
            if points.isEmpty {board.canvasDidTapKey(key)}
            else {
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let pt=CGPoint(x:points[i].0*canvas.bounds.width,y:points[i].1*canvas.bounds.height)
                let hit=try XCTUnwrap(canvas.keyAt(point:pt))
                XCTAssertEqual(hit.id,key.id,raw)
                canvas.deliver(hit,at:pt,contactMs:22)
            }
            board.textDidChange(nil)
        }
    }
    @MainActor private func boundary(_ board:KeyboardViewController,_ keys:[KeySpec])throws {
        board.canvasDidTapKey(try XCTUnwrap(keys.first{$0.id=="space"}))
        board.textDidChange(nil)
    }
    @MainActor private func waitForStrip(_ board:KeyboardViewController) async throws {
        board.waitForTestEngine()
        for _ in 0..<100 {
            if board.testSuggestions.count>=2 {return}
            try await Task.sleep(nanoseconds:5_000_000)
        }
        // Some valid literals only have one safe strip item; allow
        // the completed worker a bounded callback before inspecting it.
        try await Task.sleep(nanoseconds:25_000_000)
    }
    @MainActor func testManualTitleAndAutomaticSentenceCapitalUseRealContactDecision() async throws {
        let (suite,defaults,doc,board,keys)=try setup()
        defer{defaults.removePersistentDomain(forName:suite)}
        let native=OfflineEngineWrapper()
        let p=LocalProfile(defaults).value
        native.setLetterCenters(keys);native.configure(p);_ = native.suggestSync(token:"ready")
        for row in literals {
            let prev=String(row.prefix.split(separator:" ").last!)
            let previousTextOnly=native.boundaryCandidate(token:row.raw,previous:prev)
            XCTAssertNotNil(previousTextOnly,"old text-only lane reproduction "+row.raw)
            XCTAssertNotEqual(previousTextOnly?.word,row.raw)
            let taps=row.points.map{CGPoint(x:$0.0,y:$0.1)}
            XCTAssertNil(native.boundaryCandidate(token:row.raw,previous:row.prefix,points:taps))
            let cap=String(row.raw.prefix(1)).uppercased()+String(row.raw.dropFirst())
            for manual in [true,false] {for warm in [false,true] {
                let prefix=row.prefix+(manual ? " " : ". ")
                doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
                try type(row.raw,points:row.points,board:board,keys:keys,manualFirst:manual)
                XCTAssertEqual(doc.text,prefix+cap)
                if warm {
                    try await waitForStrip(board)
                    XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply},cap)
                }
                try boundary(board,keys)
                XCTAssertEqual(doc.text,prefix+cap+" ","title/sentence \(manual) warm \(warm)")
            }}
        }
        // Explicit Shift after an automatic initial capital also makes this
        // a manually cased token, rather than authorising lower-case rewrite.
        for warm in [false,true] {
            doc.documentIdentifier=UUID();doc.text="";board.textDidChange(nil)
            try type("tomorro",points:[],board:board,keys:keys,manualAt:4)
            XCTAssertEqual(doc.text,"TomoRro")
            if warm {try await waitForStrip(board);XCTAssertTrue(board.testSuggestions.allSatisfy{!$0.autoApply})}
            try boundary(board,keys)
            XCTAssertEqual(doc.text,"TomoRro ")
        }
    }
    func testContextualPrefixPermissionKeepsRomanAndPlaceGuessesManual() {
        XCTAssertTrue(MixedWords.mayReuseNativePrefix("station",after:"metro"))
        XCTAssertTrue(MixedWords.mayReuseNativePrefix("meet",after:"ekkada"))
        XCTAssertTrue(MixedWords.mayReuseNativePrefix("at",after:"meeting"))
        XCTAssertFalse(MixedWords.mayReuseNativePrefix("station",after:"bhai"))
        XCTAssertFalse(MixedWords.mayReuseNativePrefix("aisa",after:"kaiku"))
        XCTAssertFalse(MixedWords.mayReuseNativePrefix("aate",after:"wapas"))
        XCTAssertFalse(MixedWords.mayReuseNativePrefix("lo",after:"office"))
        XCTAssertFalse(MixedWords.mayReuseNativePrefix("Ameerpet",after:"chalo"))
        XCTAssertTrue(MixedWords.blocksNativePrefixCandidate("aisa",typed:"ais",after:"kaiku"))
        XCTAssertTrue(MixedWords.blocksNativePrefixCandidate("Ameerpet",typed:"ameerp",after:"chalo"))
        XCTAssertFalse(MixedWords.blocksNativePrefixCandidate("station",typed:"statio",after:"metro"))
    }
    @MainActor func testMixedSeedDictionaryRepairMatchesImmediateAndWarmStrip() async throws {
        let (suite,defaults,doc,board,keys)=try setup()
        defer{defaults.removePersistentDomain(forName:suite)}
        let rows:[(String,String,String,[(Double,Double)])]=[
            ("at a ","meetijg","meeting",[(0.804739,0.716193),(0.276083,0.381272),(0.277629,0.395979),(0.428624,0.378160),(0.761100,0.399808),(0.716076,0.619792),(0.502174,0.529694)]),
            ("is required ","tomorro","tomorrow",[]),
            ("please check ","boryani","biryani",[(0.605778,0.691952),(0.822337,0.409000),(0.329395,0.448137),(0.563284,0.381640),(0.095800,0.589093),(0.695032,0.741199),(0.776056,0.378391)]),
            ("the ","meetin","meeting",[]),
            ("metro ","statio","station",[]),
            ("metro ","statio","station",[(0.171244,0.535890),(0.456626,0.465467),(0.071833,0.516655),(0.485198,0.373014),(0.765900,0.416715),(0.819250,0.429586)]),
            ("use the. ","postponng","Postponing",[(0.977443,0.392485),(0.853784,0.393272),(0.195016,0.596165),(0.417339,0.442029),(0.973079,0.333505),(0.881425,0.353951),(0.729461,0.679524),(0.727279,0.696039),(0.483070,0.612680)])
        ]
        for (prefix,raw,target,points) in rows {for warm in [false,true] {
            doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
            try type(raw,points:points,board:board,keys:keys)
            if warm {
                board.waitForTestEngine()
                for _ in 0..<100 {
                    if board.testSuggestions.first?.word==target && board.testSuggestions.first?.autoApply==true {break}
                    try await Task.sleep(nanoseconds:5_000_000)
                }
                XCTAssertEqual(board.testSuggestions.first?.word,target,raw)
                XCTAssertTrue(board.testSuggestions.first?.autoApply==true,raw)
            }
            try boundary(board,keys)
            XCTAssertEqual(doc.text,prefix+target+" ","\(raw) warm \(warm)")
        }}
        // Roman/Urdu spellings previously observed as literal controls.
        // The ordinary English seed change must never broaden this lane.
        for (prefix,raw) in [("un ka ","izhar"),("jo mujhy ","axha"),("aur ","baaz"),("inhein jail ","bhaj")] {
            for warm in [false,true] {
                doc.documentIdentifier=UUID();doc.text=prefix;board.textDidChange(nil)
                try type(raw,points:[],board:board,keys:keys)
                if warm{try await waitForStrip(board)}
                try boundary(board,keys)
                XCTAssertEqual(doc.text,prefix+raw+" ")
            }
        }
    }
}
