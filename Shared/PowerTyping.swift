import SwiftUI

enum MixedWords {
    static let groups = [
        "haan nahi yaar bhai chalo jaldi kaiku nakko kirrak mast kya haal hai theek ho tum kal milte hain abhi aaj ghar pe aa raha hoon kahan kab kaise acha accha karo karna karte mujhe bhi chai piyenge baad mein bolo batao chal fir phir se thoda tumhara hau miya miyan ich idhar udhar kidhar baigan kaiko kayko hona boliye pahuncha pahuche pahunch kaam nikla nikal gaya aana jaana ruk abich badhiya mastan zabardast aaram vaise waise wapas vapas nakko mereko tereko",
        "nenu nuvvu meeru manam naaku neeku ikkada ekkada ela unnaru unnava undi unnanu emaindi entha em chestunnav chestunna bagunnara bagunnanu baagundi vastunna vasthunna vastava veldam cheppu cheppandi raava sare kada avunu kaadu ledu andi anna akka thammudu bava repu ivala inka aina enduku chala ippudu kavali tinava tinnava podam raa vaddhu kaluddam chuddam",
        "Ameerpet Sanathnagar Hyderabad Balanagar Kondapur Kukatpally Gachibowli Madhapur Secunderabad Begumpet Miyapur biryani dosa tiffin metro office meeting call lunch dinner tonight tomorrow"
    ]
    static let telugu=Set(groups[1].split(separator:" ").map(String.init))
    static let words=groups.joined(separator:" ").split(separator:" ").map(String.init)
    // Fuzzy names stay manual. Only unique, single extra letters qualify for repair.
    private static let places=words.filter{$0.first?.isUppercase==true}
    static let regionalPlaces=Set(places.map{$0.lowercased()})
    // The last group is place names plus ordinary English conversation.
    // Its lowercase non-dialect entries may reuse native dictionary
    // correction evidence. Roman Hindi/Telugu seed forms remain manual.
    static let ordinarySeeds=Set(groups[2].split(separator:" ").map(String.init).filter{
        $0==$0.lowercased() && !roman.contains($0) && !telugu.contains($0)
    })
    static func extraLetterPlace(_ token:String)->String? {
        guard (9...22).contains(token.count), Profile.allowed(token) else {return nil}
        let key=token.lowercased()
        let matches=places.filter { name in
            let target=name.lowercased()
            guard key.count==target.count+1,key.first==target.first,key.last==target.last else {return false}
            return key.indices.contains { i in
                var short=key
                short.remove(at:i)
                return short==target
            }
        }
        return matches.count==1 ? matches.first : nil
    }
    static func nearbyPlace(_ token:String)->String? {
        guard token.count>=6,token.count<=22,Profile.allowed(token) else {return nil}
        let key=token.lowercased()
        let hits=places.filter { name in
            let target=name.lowercased()
            guard key.first==target.first,key != target,key.count==target.count else {return false}
            let misses=zip(key,target).filter{$0.0 != $0.1}
            if misses.count<=2 {return true}
            return key.count>=8 && misses.count==3 && misses.allSatisfy { pair in
                ["qwertyuiop","asdfghjkl","zxcvbnm"].contains { row in
                    guard let x=row.firstIndex(of:pair.0),let y=row.firstIndex(of:pair.1) else {return false}
                    return abs(row.distance(from:x,to:y))==1
                }
            }
        }
        return hits.count==1 ? hits.first : nil
    }
    static let keep=Set(words.map{$0.lowercased()})
    // Roman Hindi has no single standard spelling. Match vowel length
    // variants in context, without changing the spelling the user chose.
    static let roman=Set((groups[0]+" nahi nahin kyu kyun nahiin mujhe tumhe mujko aap apna apne mera meri hum ham hamara apun haan kaiko kayko mereko tereko mat abhi baadme yahan aise waise vaise wapas vapas waapas vaapas wahi vahi wahin vahin waha vaha wahan vahan wo vo woh voh wala vala wale vale wali vali waqt vaqt wajah vajah waisehi vaisehi warna varna waah vaah waisa vaisa waisi vaisi waali vaali waale vaale wahanse vahanse waalon vaalon walon valon aana jaana jaana padega paise nahi tha thi hoga hogi haina samjha bolna aata karunga karenge karlo chalega karu chalna thik bohot bahut zyada thoda sahi waqt khana kha liya hua gaya gaya milenge dost dostoon pyaar dil kaam acchi achhi achha badiya badhiya bilkul shukriya acha pakka karo yaar kya bas toh mai mujhe ko ka ke ki aur par pe ne na ab tak se hi").split(separator:" ").map(String.init))
    private static func skeleton(_ word:String)->String {
        var result=""
        for ch in word.replacingOccurrences(of:"ee",with:"i") {
            if "aeiou".contains(ch),let last=result.last,"aeiou".contains(last) {continue}
            result.append(ch)
        }
        return result.replacingOccurrences(of:"chh",with:"ch")
    }
    static let variants=Set(roman.filter{$0.count>=3}.map{skeleton($0)})
    static func preserves(_ token:String,after previous:String)->Bool {
        let word=token.lowercased()
        if keep.contains(word) || roman.contains(word) {return true}
        // Conversational emphasis of the documented Hindi/Urdu interjection
        // are/arey is not an English typo in a local conversation. Do not
        // globally exempt it or treat the English word "are" as Roman context.
        if word=="arree",previous.lowercased()=="arey" {return true}
        guard (3...20).contains(word.count),roman.contains(previous.lowercased()) else {return false}
        // Narrow contextual spellings, not unrestricted English literals.
        // The transliterated Hindi word milta and joined conversational
        // dekh + lo must not silently change after a known Roman-Hindi word.
        if ["milta","dekhlo"].contains(word) {return true}
        if variants.contains(skeleton(word)) {return true}
        let endings=["unga","engi","enge","wala","wali","waale","raha","rahi","kya","rahe"]
        return endings.contains{word.count>$0.count+1 && word.hasSuffix($0)}
    }
    static let pairs:[String:[String]]=[
        "hau":["miya","bhai","ich"],"kaiku":["aisa","bhai"],"nakko":["yaar","bhai"],
        "wapas":["aa","kab","aate"],"vapas":["aa","kab","aate"],
        "vaise":["bhi","toh"],"waise":["bhi","toh"],"idhar":["ich","aa"],"kirrak":["hai","bhai"],
        "ela":["unnaru","unnava"],"em":["chestunnav","chestunna"],"nenu":["vastunna","ikkada"],
        "nuvvu":["ekkada","ela"],"ekkada":["unnava","meet"],"repu":["meeting","kaluddam","office"],
        "ivala":["office","lunch"],"office":["ki","mein","lo"],"meeting":["undi","hai","at"],
        "kya":["haal","hai"],"kaise":["ho","hain"],"kal":["milte","office"],"milte":["hain","hai"],
        "chalo":["yaar","bhai","Ameerpet"],"bhai":["kal","repu","call"],"metro":["station","lo"],
        "ghar":["pe","ja"],"aa":["raha","ja"],"raha":["hoon","hai"],"haan":["bhai","yaar"]]
    // These already-authored contextual pair entries are ordinary English
    // (not Roman/Telugu or regional names). This labels existing suggestions
    // only: no vocabulary, score or native repair decision is added.
    private static let ordinaryContextTargets:[String:Set<String>]=[
        "ekkada":["meet"],"meeting":["at"],"metro":["station"]
    ]
    static func auxiliaryPrefix(_ previous:String,_ prefix:String)->String? {
        let local=telugu.contains(previous.lowercased()) || roman.contains(previous.lowercased())
        return local || prefix.count>=4 ? candidates(previous,prefix).first : nil
    }
    static func mayReuseNativePrefix(_ word:String,after previous:String)->Bool {
        let w=word.lowercased(),p=previous.lowercased()
        return ordinarySeeds.contains(w) || ordinaryContextTargets[p]?.contains(w)==true
    }
    static func blocksNativePrefixCandidate(_ target:String,typed:String,after previous:String)->Bool {
        let top=target.lowercased()
        if let place=nearbyPlace(typed) {return place.lowercased()==top}
        // A non-prefix motor correction cannot equal a prefix-only auxiliary
        // completion. Avoid scanning the seed list on ordinary boundaries.
        guard top.hasPrefix(typed.lowercased()),top != typed.lowercased() else {return false}
        guard let extra=auxiliaryPrefix(previous,typed),extra.lowercased()==top else {return false}
        return !mayReuseNativePrefix(extra,after:previous)
    }
    static func candidates(_ previous:String,_ prefix:String)->[String] {
        let contextual=pairs[previous.lowercased()] ?? []
        if prefix.isEmpty {return contextual}
        let p=prefix.lowercased()
        return (contextual + (p.count>=2 ? words : [])).filter{$0.lowercased().hasPrefix(p) && $0.lowercased() != p}
    }
}

enum WordDrag {
    static func suffix(_ before:String, count:Int)->String {
        var rest=before[...]
        for _ in 0..<min(8,max(0,count)) {
            while rest.last==" " || rest.last=="\t" {rest=rest.dropLast()}
            guard let last=rest.last,!last.isNewline else {break}
            while let c=rest.last,!c.isWhitespace {rest=rest.dropLast()}
        }
        if rest.isEmpty && before.count>=96 {return ""}
        return String(before[rest.endIndex...])
    }
}

enum PocketMath {
    static func solve(_ text:String)->String? {
        let a=Array(text)
        guard !a.isEmpty,a.count<=60 else {return nil}
        var i=0
        func number()->Decimal? {
            let start=i
            if i<a.count && a[i]=="-" {i+=1}
            var dot=false,digits=0
            while i<a.count {
                if a[i].isNumber {digits+=1}
                else if a[i]=="." && !dot {dot=true}
                else {break}
                i+=1
            }
            guard digits>0, digits<=18, var n=Decimal(string:String(a[start..<i]),locale:Locale(identifier:"en_US_POSIX")) else {return nil}
            if i<a.count && a[i]=="%" {n/=100;i+=1}
            return n
        }
        guard var term=number() else {return nil}
        var sum=Decimal.zero
        while i<a.count {
            let op=a[i];i+=1
            guard let n=number() else {return nil}
            switch op {
            case "+":sum+=term;term=n
            case "-":sum+=term;term = -n
            case "*":term*=n
            case "/":guard n != 0 else {return nil};term/=n
            default:return nil
            }
        }
        var result=sum+term,rounded=Decimal.zero
        guard !result.isNaN else {return nil}
        NSDecimalRound(&rounded,&result,10,.plain)
        return NSDecimalNumber(decimal:rounded).stringValue
    }
}

struct PocketPad:View {
    let insert:(String)->Void
    let close:()->Void
    @State private var expr=""
    @State private var warn=false
    var body:some View {
        VStack(spacing:4){
            HStack {
                Button("Close",action:close)
                Spacer()
                Text(warn ? "Check expression" : expr.isEmpty ? "0" : expr).font(.headline.monospacedDigit()).lineLimit(1).truncationMode(.head)
                Spacer()
                Button("Insert"){if let result=PocketMath.solve(expr){insert(result)}else{warn=true}}.buttonStyle(.borderedProminent)
            }
            ForEach(["789/⌫","456*C","123-","0.%+="],id:\.self){ row in
                HStack(spacing:4){
                    ForEach(Array(row),id:\.self){ c in
                        Button {
                            warn=false
                            if c=="C" {expr=""}
                            else if c=="⌫" {expr=String(expr.dropLast())}
                            else if c=="=" {if let result=PocketMath.solve(expr){expr=result}else{warn=true}}
                            else if expr.count<60 {expr.append(c)}
                        } label:{ Text(String(c)).font(.headline).frame(maxWidth:.infinity,maxHeight:.infinity).background(.thinMaterial,in:RoundedRectangle(cornerRadius:9)) }
                    }
                }
            }
        }.padding(6).background(.regularMaterial)
    }
}
