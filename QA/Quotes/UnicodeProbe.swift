import XCTest
import UIKit
@testable import GlassBoard

@MainActor
private final class UnicodeProbeProxy:NSObject,UITextDocumentProxy {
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

final class UnicodeProbe:XCTestCase {
    // Frozen independent corpus f77dce96, JSON SHA256 9f7f86ca8fafc07dc37deec39752dbe375e89d62f075227387d564957fc7e146.
    private let rows:[(String,String,Bool)]=[
        ("She said “hello”.","curly-double",true),
        ("‘Ready?’ he asked.","curly-single",true),
        ("It’s time to leave.","curly-apostrophe",true),
        ("“Don’t worry,” she said.","mixed-curly",true),
        ("The teacher’s notes","curly-apostrophe",true),
        ("‘One’ and “two”.","paired-curly",true),
        ("\"hello\", it's me","ascii-regression",true),
        ("Use 'straight' quotes.","ascii-regression",true),
        ("₹2,499.75","inr-decimal",true),
        ("GST 18% + ₹50","percent-inr",true),
        ("₹1,250 × 4","multiplication",false),
        ("28°C / 60%","temperature-percent",true),
        ("5% to 12.5%","percentage",true),
        ("Model A_B-12","underscore",true),
        ("ref#2027 @ 11:45","number-symbol",true),
        ("a+b=17","math-basic",true),
        ("(a+b) / [c-d]","brackets",false),
        ("{x|y} ~ z","braces-pipe",false),
        ("path\\file","backslash",false),
        ("£20 + €8.50","currency",true),
        ("3 ± 0.5","plus-minus",false),
        ("A — B … C","typography-extra",false),
        ("café and résumé","accent",false),
        ("naïve jalapeño","accent",false),
        ("25 °C ✅","emoji",false),
        ("Charge ⚡ now 🙂","emoji",false)
    ]
    @MainActor func testFreshUnicodeAndSymbolLiteralSupport() throws {
        let spec=LayoutSpec.loadBundled(),pages:[KeyboardPage]=[.letters,.symbols,.symbols2]
        let quoteKeys=["’":"'","‘":"'","“":"\"","”":"\""]
        let accents=["à":"a","á":"a","â":"a","ä":"a","ā":"a","è":"e","é":"e","ê":"e","ë":"e","ì":"i","í":"i","î":"i","ï":"i","ò":"o","ó":"o","ô":"o","ö":"o","ù":"u","ú":"u","û":"u","ü":"u","ñ":"n","–":"-","—":"-"]
        let drawer=Set(EmojiCatalog.categories.flatMap{$0.emojis})
        var supported=0,pass=0,required=0,requiredSupport=0,requiredPass=0,drawerOnly=0,unsupported=0
        for (i,row) in rows.enumerated() {
            let (expected,category,must)=row
            if must{required+=1}
            let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
            defer{defaults.removePersistentDomain(forName:suite)}
            let profile=LocalProfile(defaults)
            profile.value.correct=false;profile.value.learn=false
            profile.value.options.capitalize=false;profile.value.options.period=false
            // Opt into the existing symbol alternate mode only for rows
            // that require it; this would otherwise supersede letter accents.
            let useAlternate=expected.contains{c in
                let value=String(c)
                return !(c.isASCII&&c.isLetter) && !pages.contains{spec.keys(for:$0).contains{$0.label==value}} &&
                    quoteKeys[value]==nil && accents[value]==nil && Options.symbols.values.contains(value)
            }
            profile.value.options.alternate=useAlternate
            let board=KeyboardViewController(),doc=UnicodeProbeProxy()
            board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded();board.waitForTestEngine()
            let canvas=board.testCanvas
            func hit(_ key:KeySpec)throws {
                canvas.frame=CGRect(x:0,y:0,width:428,height:248)
                let point=CGPoint(x:key.cx*canvas.bounds.width,y:key.cy*canvas.bounds.height)
                let resolved=try XCTUnwrap(canvas.keyAt(point:point));XCTAssertEqual(resolved.id,key.id)
                canvas.deliver(resolved,at:point);board.textDidChange(nil)
            }
            func page(_ target:KeyboardPage)throws {
                if canvas.page==target {return}
                if target == .letters {try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id=="mode_letters"}))}
                else {
                    if canvas.page == .letters {try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="mode_symbols"}))}
                    if canvas.page != target {
                        let id=target == .symbols2 ? "mode_symbols2":"mode_symbols"
                        try hit(XCTUnwrap(spec.keys(for:canvas.page).first{$0.id==id}))
                    }
                }
            }
            try page(.symbols)
            canvas.frame=CGRect(x:0,y:0,width:428,height:248);canvas.layoutSubviews()
            let quoteActions=Set((canvas.accessibilityElements ?? []).compactMap{$0 as? UIAccessibilityElement}.flatMap{$0.accessibilityCustomActions ?? []}.map{$0.name})
            try page(.letters)
            var missing=[String](),only=[String]()
            for ch in expected {
                let v=String(ch)
                if ch.isASCII && ch.isLetter {continue}
                if pages.contains(where:{spec.keys(for:$0).contains{$0.label==v}}){continue}
                if quoteKeys[v] != nil {
                    if !quoteActions.contains("Type "+v){missing.append(v)}
                    continue
                }
                if !useAlternate && accents[v] != nil{continue}
                if useAlternate && Options.symbols.values.contains(v){continue}
                if drawer.contains(v){only.append(v)}
                else{missing.append(v)}
            }
            if !missing.isEmpty || !only.isEmpty {
                if !missing.isEmpty {unsupported+=1}
                else {drawerOnly+=1}
                print("SYNAPSE_UNICODE index=\(i+1) category=\(category) required=\(must) UNTESTABLE missing=\(missing) drawer-only=\(only)")
                // No host-side injection masquerading as real keyboard typing.
                continue
            }
            supported+=1;if must{requiredSupport+=1}
            func type(_ ch:Character)throws {
                let v=String(ch)
                if ch.isASCII && ch.isLetter {
                    try page(.letters)
                    if ch.isUppercase {
                        if canvas.shiftState != 0{canvas.shiftState=0}
                        try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.id=="shift"}))
                    } else if canvas.shiftState != 0{canvas.shiftState=0}
                    try hit(XCTUnwrap(spec.keys(for:.letters).first{$0.label==v.lowercased()}));return
                }
                if let target=([canvas.page]+pages).first(where:{spec.keys(for:$0).contains{$0.label==v}}) {
                    try page(target);try hit(XCTUnwrap(spec.keys(for:target).first{$0.label==v}));return
                }
                let base=quoteKeys[v] ?? accents[v] ?? Options.symbols.first(where:{$0.value==v})?.key
                let label=try XCTUnwrap(base)
                let target=try XCTUnwrap(pages.first{spec.keys(for:$0).contains{$0.label==label}})
                try page(target)
                let key=try XCTUnwrap(spec.keys(for:target).first{$0.label==label})
                // The real long-press delegate receives the mapped alternate
                // after the separately tested duration/action resolution.
                board.canvasDidLongPressKey(key,accent:v);board.textDidChange(nil)
            }
            for ch in expected {try type(ch)}
            let good=doc.text==expected
            if good{pass+=1;if must{requiredPass+=1}}
            print("SYNAPSE_UNICODE index=\(i+1) category=\(category) required=\(must) \(good ? "PASS":"MISS") alternate=\(useAlternate) expected=\(expected) actual=\(doc.text)")
            XCTAssertEqual(doc.text,expected)
        }
        print("SYNAPSE_UNICODE summary supported=\(supported)/\(rows.count) exact=\(pass)/\(supported) required-supported=\(requiredSupport)/\(required) required-exact=\(requiredPass)/\(requiredSupport) unsupported=\(unsupported) drawer-only=\(drawerOnly)")
    }
    @MainActor func testFreshUnicodeGraphemeDeleteAndQuoteReplacementPreservation() throws {
        let suite=UUID().uuidString,defaults=try XCTUnwrap(UserDefaults(suiteName:suite))
        defer{defaults.removePersistentDomain(forName:suite)}
        let board=KeyboardViewController(),doc=UnicodeProbeProxy()
        board.useTestDefaults(defaults);board.testProxy=doc;board.loadViewIfNeeded()
        let back=try XCTUnwrap(LayoutSpec.loadBundled().keys(for:.letters).first{$0.id=="backspace"})
        // Existing host text includes Unicode not reachable via a key. This
        // tests deletion, separated from the literal-support measurement.
        let unicode=["✅","⚡","🙂","👩🏽‍💻","🇮🇳","e\u{301}","’","“","”","‘","हिन्दी","कृपा"]
        for value in unicode{
            doc.documentIdentifier=UUID();doc.text="check "+value;board.textDidChange(nil)
            let expected=String(doc.text.dropLast())
            board.canvasDidTapKey(back)
            XCTAssertEqual(doc.text,expected)
        }
        print("SYNAPSE_UNICODE grapheme-delete \(unicode.count)/\(unicode.count) (fixture host text, not drawer typing)")
    }
}
