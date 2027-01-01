import Foundation

/// Immutable mmap-friendly generated index of the existing Unicode 17/CLDR 48
/// catalogue and authored aliases. No drawer search tree, network, or history.
struct ContextualEmojiIndex: Sendable {
    struct Match: Equatable, Sendable {
        let glyph: String
        let phrase: String
    }
    private let bytes: Data
    private let termCount: Int, glyphCount: Int, edgeCount: Int
    private let termsAt: Int, postingsAt: Int, glyphsAt: Int
    private let versionsAt: Int, edgesAt: Int, termBytesAt: Int, glyphBytesAt: Int

    private static func u16(_ d: Data, _ i: Int) -> Int {
        Int(d[i]) | Int(d[i+1]) << 8
    }
    private static func u32(_ d: Data, _ i: Int) -> Int {
        Int(d[i]) | Int(d[i+1]) << 8 | Int(d[i+2]) << 16 | Int(d[i+3]) << 24
    }
    init?(data: Data) {
        guard data.count >= 24, data.count <= 300_000,
              Array(data.prefix(4)) == [69,77,68,49] else { return nil }
        let t=Self.u32(data,4), g=Self.u32(data,8), e=Self.u32(data,12)
        let tb=Self.u32(data,16), gb=Self.u32(data,20)
        guard (1...8192).contains(t), (1...4096).contains(g),
              (1...32768).contains(e), (1...150_000).contains(tb),
              (1...100_000).contains(gb) else { return nil }
        let to=24, po=to+4*(t+1), go=po+4*(t+1)
        let vo=go+4*(g+1), eo=vo+2*g, ts=eo+2*e, gs=ts+tb
        guard gs+gb==data.count else { return nil }
        func validOffsets(_ at:Int,_ n:Int,_ last:Int,_ nonEmpty:Bool)->Bool {
            guard Self.u32(data,at)==0,Self.u32(data,at+4*n)==last else{return false}
            var old=0
            for i in 1...n {
                let next=Self.u32(data,at+4*i)
                guard next<=last,(nonEmpty ? next>old : next>=old) else{return false};old=next
            }
            return true
        }
        guard validOffsets(to,t,tb,true), validOffsets(po,t,e,true),
              validOffsets(go,g,gb,true) else{return nil}
        // Validate sorted ASCII keys and valid UTF-8 glyphs before lookup.
        var prior=""
        for i in 0..<t {
            let l=ts+Self.u32(data,to+4*i),h=ts+Self.u32(data,to+4*(i+1))
            guard h-l<=64,let key=String(data:data[l..<h],encoding:.utf8),
                  key>prior,key.utf8.allSatisfy({$0==32 || (97...122).contains($0)}) else{return nil}
            prior=key
        }
        for i in 0..<g {
            let l=gs+Self.u32(data,go+4*i),h=gs+Self.u32(data,go+4*(i+1))
            guard h-l<=128,let glyph=String(data:data[l..<h],encoding:.utf8),!glyph.isEmpty,
                  (1...170).contains(Self.u16(data,vo+2*i)) else{return nil}
        }
        for i in 0..<e where Self.u16(data,eo+2*i)>=g {return nil}
        bytes=data;termCount=t;glyphCount=g;edgeCount=e;termsAt=to;postingsAt=po;glyphsAt=go
        versionsAt=vo;edgesAt=eo;termBytesAt=ts;glyphBytesAt=gs
    }
    private final class ResourceToken {}
    static func load() -> ContextualEmojiIndex? {
        for bundle in [Bundle.main,Bundle(for:ResourceToken.self)] {
            guard let url=bundle.url(forResource:"emoji_prediction_index",withExtension:"bin"),
                  let size=try? url.resourceValues(forKeys:[.fileSizeKey]).fileSize,
                  size>0,size<=300_000,
                  let d=try? Data(contentsOf:url,options:.mappedIfSafe),
                  let result=Self(data:d) else{continue}
            return result
        }
        return nil
    }
    private func term(_ i:Int)->String {
        let l=termBytesAt+Self.u32(bytes,termsAt+4*i)
        let h=termBytesAt+Self.u32(bytes,termsAt+4*(i+1))
        return String(decoding:bytes[l..<h],as:UTF8.self)
    }
    func lookup(_ key:String,version:Int,limit:Int=2)->[Match] {
        guard !key.isEmpty,key.utf8.count<=64,limit>0 else{return []}
        var lo=0,hi=termCount
        while lo<hi {
            let mid=lo+(hi-lo)/2
            if term(mid)<key{lo=mid+1}else{hi=mid}
        }
        guard lo<termCount,term(lo)==key else{return []}
        let start=Self.u32(bytes,postingsAt+4*lo),end=Self.u32(bytes,postingsAt+4*(lo+1))
        var out=[Match]()
        for i in start..<end {
            let id=Self.u16(bytes,edgesAt+2*i)
            guard Self.u16(bytes,versionsAt+2*id)<=version else{continue}
            let l=glyphBytesAt+Self.u32(bytes,glyphsAt+4*id),h=glyphBytesAt+Self.u32(bytes,glyphsAt+4*(id+1))
            out.append(Match(glyph:String(decoding:bytes[l..<h],as:UTF8.self),phrase:key))
            if out.count>=min(limit,8){break}
        }
        return out
    }
    /// Bounded current composing sentence only. No fuzzy prefixes or
    /// unrelated previous messages. Uncertain overloaded terms abstain.
    func suggest(before:String, version:Int)->[Match] {
        let bounded=String(before.suffix(96))
        let sentence=String(bounded.replacingOccurrences(of:"’",with:"'").suffix(96))
        // Do not suggest from URLs, emails, paths, shell syntax, numeric tokens,
        // or contexts ending in punctuation. Caller adds field/identity gates.
        guard !sentence.isEmpty,
              !sentence.contains(where: {"@/\\`:=#$<>".contains($0)}),
              let end=sentence.last,end.isASCII,end.isLetter || end==" " else{return []}
        let last=sentence.split(whereSeparator:{".!?\n".contains($0)}).last.map(String.init) ?? ""
        let normalized=last.lowercased().replacingOccurrences(of:"'",with:"")
        let tokens=normalized.split(whereSeparator:{!$0.isASCII || !$0.isLetter}).suffix(6).map(String.init)
        guard !normalized.contains(where:{$0.isNumber}),
              let word=tokens.last,word.utf8.count>=2,
              !tokens.contains(where:{$0.count>32}) else{return []}
        let utterance=tokens.joined(separator:" ")
        let words=Set(tokens.dropLast())
        // Controlled sense cues: explicit evidence only, not an inference
        // about the user's health, personality, or somebody else's message.
        let negated=words.contains("not") || words.contains("never") || words.contains("dont") || words.contains("isnt")
        func has(_ cues:[String])->Bool { !words.isDisjoint(with:cues) }
        func offers(_ glyphs:[String])->[Match] {
            // All authored sense glyphs are from the existing catalogue;
            // minimum version of this set is <=151.
            guard version>=151 else{return []}
            return glyphs.prefix(2).map{Match(glyph:$0,phrase:word)}
        }
        if ["sick","cold","hot","dead","killer","crying","cool","fire","lit","mad","bomb","bat","mouse","chill"].contains(word) {
            guard !negated else{return []}
            let praise=has(["dude","bro","thats","that","awesome","amazing","absolutely","feature","song","track","game","edit","build","movie","looks"])
            let person=has(["im","am","feel","feeling","got","have","hes","shes","been","fever"])
            let weather=has(["weather","outside","winter","snow","wind","summer","temperature","freezing","room"])
            let food=has(["food","sauce","curry","spicy","pepper","chilli","chili","meal","soup","tea","coffee"])
            let humour=has(["lol","lmao","rofl","funny","laughing","hilarious"])
            switch word {
            case "sick":
                if utterance.hasSuffix("sick of this") {return []}
                if praise && !person{return offers(["🔥","😎"])}
                if person && !praise{return offers(["🤒","🤢"])}
                return []
            case "cold":
                if has(["got","have","caught"]) && !weather{return offers(["🤧","🤒"])}
                if weather && !food{return offers(["🥶","❄️"])}
                return []
            case "hot":
                if food && !weather{return offers(["🌶️","🥵"])}
                if weather && !food{return offers(["🥵","☀️"])}
                return []
            case "cool":
                if weather{return offers(["❄️","🥶"])}
                if praise || tokens.count==1{return offers(["😎","🆒"])}
                return lookup(word,version:version)
            case "dead":return humour ? offers(["💀","😂"]):[]
            case "killer":return praise ? offers(["🔥","💯"]):[]
            case "crying":return humour ? offers(["😂","🤣"]):has(["sad","upset","hurt","miss","cry"]) ? offers(["😢","😭"]):[]
            case "fire":return offers(["🔥"])
            case "lit":return praise ? offers(["🔥","🎉"]):[]
            case "mad":return has(["angry","upset","really","so","im"]) ? offers(["😡"]):[]
            case "bomb":return praise && !has(["actual","attack","threat","explosive"]) ? offers(["🔥"]):[]
            case "bat":return has(["cricket","baseball","sport","ball"]) ? offers(["🏏"]):has(["animal","cave","vampire"]) ? offers(["🦇"]):[]
            case "mouse":return has(["computer","laptop","click","wireless","gaming"]) ? offers(["🖱️"]):has(["animal","rodent","pet"]) ? offers(["🐭"]):[]
            case "chill":return has(["relax","just","music","vibe"]) ? offers(["😌"]):weather ? offers(["🥶"]):[]
            default:break
            }
        }
        let excluded:Set<String>=["the","a","an","is","am","are","was","were","be","to","of","in","at","for","and","or","it","this","that","i","you","he","she","we","they","my","your","our","not","no","yes","as","by","on","with","from"]
        for count in stride(from:min(4,tokens.count),through:1,by:-1) {
            let phrase=tokens.suffix(count).joined(separator:" ")
            if count==1 && excluded.contains(phrase){return []}
            let results=lookup(phrase,version:version)
            if !results.isEmpty{return results}
        }
        return []
    }
}

/// Compact catalogue lazily loaded away from the keyboard's main actor.
/// Cancellation prevents an obsolete request from starting another lookup.
actor ContextualEmojiWorker {
    private var index:ContextualEmojiIndex?
    private var attempted=false
    func suggestion(before:String,version:Int)->ContextualEmojiIndex.Match? {
        guard !Task.isCancelled else{return nil}
        if !attempted {attempted=true;index=ContextualEmojiIndex.load()}
        guard !Task.isCancelled else{return nil}
        return index?.suggest(before:before,version:version).first
    }
}
