import Foundation

/// Generated RGI emoji and CLDR keyword strings. Loaded only when the emoji
/// drawer is used; no network, fonts, or images are included.
final class UnicodeEmojiLibrary: Sendable {
    struct Entry: Decodable, Sendable {
        let e: String  // complete Unicode sequence
        let n: String  // English Unicode short name
        let v: Int     // emoji version multiplied by ten
        let g: Int     // group index
        let k: String  // CLDR keywords
        let b: String? // existing base for skin-tone variant
    }
    struct Catalog: Decodable, Sendable {
        let version:String
        let groups:[String]
        let entries:[Entry]
    }
    private final class ResourceToken {}
    private static func loadCatalog()->Catalog {
        for bundle in [Bundle.main,Bundle(for:ResourceToken.self)] {
            if let url=bundle.url(forResource:"emoji_catalog",withExtension:"json"),
               let props=try? url.resourceValues(forKeys:[.fileSizeKey]),
               let size=props.fileSize,size>0,size<=2_000_000,
               let bytes=try? Data(contentsOf:url,options:.mappedIfSafe),bytes.count<=2_000_000,
               let catalog=try? JSONDecoder().decode(Catalog.self,from:bytes),
               !catalog.groups.isEmpty,catalog.groups.count<=32,
               !catalog.entries.isEmpty,catalog.entries.count<=8192,
               Set(catalog.entries.map(\.e)).count==catalog.entries.count,
               catalog.entries.allSatisfy({!$0.e.isEmpty && $0.v>0 && catalog.groups.indices.contains($0.g)}) {
                return catalog
            }
        }
        // A missing/corrupt catalogue must not crash duplicate-key indexing.
        // The legacy quick categories remain usable.
        return Catalog(version:"unavailable",groups:[],entries:[])
    }
    // Optional, separately bounded CLDR 48 Hindi (Latin) exact fallback.
    // Do not add its phrases to the primary English/casual search index.
    private static func loadHinglish()->[String:[String]] {
        for bundle in [Bundle.main,Bundle(for:ResourceToken.self)] {
            guard let url=bundle.url(forResource:"emoji_hinglish",withExtension:"json"),
                  let props=try? url.resourceValues(forKeys:[.fileSizeKey]),
                  let size=props.fileSize,size>0,size<=64_000,
                  let bytes=try? Data(contentsOf:url,options:.mappedIfSafe),bytes.count<=64_000,
                  let decoded=try? JSONDecoder().decode([String:[String]].self,from:bytes),
                  decoded.count<=1024 else{continue}
            if decoded.allSatisfy({ pair in
                let key=pair.key,values=pair.value
                return (3...64).contains(key.utf8.count) && key==normalize(key) &&
                    key.utf8.allSatisfy{isASCIIWord($0) || $0==32} &&
                    !values.isEmpty && values.count<=16 && Set(values).count==values.count &&
                    values.allSatisfy{!$0.isEmpty && $0.utf8.count<=128}
            }) {return decoded}
        }
        return [:]
    }
    static let supportedVersion:Int = {
        if #available(iOS 26.4, *) {return 170}
        if #available(iOS 18.4, *) {return 160}
        return 151
    }()
    // Unlike a recycled object address, this remains unique across quick
    // drawer close/reopen while a previous search result is still settling.
    let searchIdentity=UUID()
    let full:Catalog
    let entries:[Entry]
    private let byEmoji:[String:Entry]
    private let variantIndex:[String:[Entry]]
    let baseEntries:[Entry]
    let categories:[(name:String,icon:String,emojis:[String])]
    private struct SearchRow: Sendable {
        let emoji:String
        let haystack:String
        let base:Bool
        let name:String
        let aliases:[String]
    }
    private let searchRows:[SearchRow]
    private let hinglish:[String:[String]]
    // Sparse postings store base row IDs only; variants are searched by the
    // explicit skin-tone path. Every posting is in original catalogue order.
    private struct Posting:Sendable {
        let key:UInt32
        let start:UInt32
        let end:UInt32
    }
    private struct PackedPostings:Sendable {
        let headers:[Posting]
        let ids:[UInt16]
        init(sorted:[UInt64]) {
            var h=[Posting](),v=[UInt16]()
            h.reserveCapacity(min(4096,sorted.count))
            v.reserveCapacity(sorted.count)
            var active:UInt32?,start=0
            for packed in sorted {
                let key=UInt32(packed>>16)
                if active != key {
                    if let prior=active {
                        h.append(Posting(key:prior,start:UInt32(start),end:UInt32(v.count)))
                    }
                    active=key;start=v.count
                }
                v.append(UInt16(truncatingIfNeeded:packed))
            }
            if let key=active {h.append(Posting(key:key,start:UInt32(start),end:UInt32(v.count)))}
            headers=h;ids=v
        }
        func range(for key:UInt32)->Range<Int>? {
            var lo=0,hi=headers.count
            while lo<hi {
                let mid=lo+(hi-lo)/2
                if headers[mid].key<key {lo=mid+1}
                else {hi=mid}
            }
            guard lo<headers.count,headers[lo].key==key else{return nil}
            let posting=headers[lo]
            return Int(posting.start)..<Int(posting.end)
        }
    }
    private let postings:PackedPostings
    private let joinedPhrases:[String:[UInt16]]
    private let vocabulary:Set<String>
    private struct SearchWord:Sendable {
        let value:String
        let start:UInt32
        let length:UInt8
    }
    private let fuzzyWords:[SearchWord]
    private let fuzzyBytes:[UInt8]
    // Offsets into words grouped by byte length, plus a sentinel.
    private let fuzzyStarts:[Int]
    /// Owned by the visible emoji drawer, not retained by the extension.
    /// Loading and index construction are performed off the main thread.
    convenience init(version:Int = UnicodeEmojiLibrary.supportedVersion,indexPairLimit:Int = 200_000,includeHinglish:Bool = true) {
        // Synchronous construction is used by deterministic catalogue tests.
        // The interactive drawer uses the cancellable factory below.
        self.init(catalog:Self.loadCatalog(),version:version,indexPairLimit:indexPairLimit,includeHinglish:includeHinglish,shouldCancel:{false})!
    }
    static func loadForDrawer(version:Int = UnicodeEmojiLibrary.supportedVersion,
                              shouldCancel:@Sendable ()->Bool)->UnicodeEmojiLibrary? {
        guard !shouldCancel() else{return nil}
        let catalog=Self.loadCatalog()
        return UnicodeEmojiLibrary(catalog:catalog,version:version,indexPairLimit:200_000,includeHinglish:true,shouldCancel:shouldCancel)
    }
    private init?(catalog:Catalog,version:Int,indexPairLimit:Int,includeHinglish:Bool,shouldCancel:@Sendable ()->Bool) {
        // JSONDecoder cannot be interrupted midway through its synchronous
        // decode. A canceled drawer skips the subsequent index work and does
        // not publish/retain a partial catalogue.
        guard !shouldCancel() else{return nil}
        let available=catalog.entries.filter{$0.v<=version}
        guard !shouldCancel() else{return nil}
        let dictionary=Dictionary(uniqueKeysWithValues:available.map{($0.e,$0)})
        let base=available.filter{row in
            guard let parent=row.b else {return true}
            return dictionary[parent]==nil
        }
        let icons=["Smileys & Emotion":"face.smiling","People & Body":"person.2","Component":"paintpalette","Animals & Nature":"pawprint","Food & Drink":"fork.knife","Travel & Places":"car","Activities":"soccerball","Objects":"lightbulb","Symbols":"number","Flags":"flag"]
        full=catalog;entries=available;byEmoji=dictionary;baseEntries=base
        variantIndex=Dictionary(grouping:available.filter{$0.b != nil},by:{$0.b!})
        categories=catalog.groups.enumerated().compactMap{index,name in
            let emojis=base.filter{$0.g==index}.map(\.e)
            guard !emojis.isEmpty else{return nil}
            return (name,icons[name] ?? "circle.grid.2x2",emojis)
        }
        guard !shouldCancel() else{return nil}
        let baseSet=Set(base.map(\.e))
        hinglish=includeHinglish ? Self.loadHinglish().compactMapValues { glyphs -> [String]? in
            let visible=glyphs.filter{baseSet.contains($0)}
            return visible.isEmpty ? nil:visible
        } : [:]
        guard !shouldCancel() else{return nil}
        var index=[SearchRow]();index.reserveCapacity(available.count)
        var pairs=[UInt64](),joined=[String:[UInt16]](),words=Set<String>()
        // Bound the temporary sorted pairs even if the resource is unusually
        // dense. An empty index uses the exact linear path, never loses results.
        let maxPairs=max(0,min(indexPairLimit,200_000))
        var canIndex=maxPairs>0
        pairs.reserveCapacity(min(maxPairs,48_000))
        for (offset,entry) in available.enumerated(){
            if offset % 64 == 0 && shouldCancel(){return nil}
            let isBase=baseSet.contains(entry.e)
            let aliases=(Self.aliases[entry.e] ?? []).map(Self.normalize)
            let name=Self.normalize(entry.n)
            let haystack=Self.normalize(entry.n+" "+entry.k+" "+aliases.joined(separator:" "))
            index.append(SearchRow(emoji:entry.e,haystack:haystack,base:isBase,name:name,aliases:aliases))
            if isBase,let rowID=UInt16(exactly:offset) {
                if canIndex {
                    let keys=Self.trigrams(haystack)
                    if keys.count>maxPairs-pairs.count {
                        canIndex=false;pairs.removeAll(keepingCapacity:false)
                    } else {
                        for key in keys {pairs.append(UInt64(key)<<16 | UInt64(rowID))}
                    }
                }
                words.formUnion(haystack.split(separator:" ").map(String.init))
                let phrases=Set([name]+entry.k.split(separator:"|").map{Self.normalize(String($0))}+aliases)
                var keys=Set<String>()
                for phrase in phrases where phrase.contains(" ") {
                    let key=phrase.replacingOccurrences(of:" ",with:"")
                    if (4...32).contains(key.count){keys.insert(key)}
                }
                for key in keys {joined[key,default:[]].append(rowID)}
            }
        }
        guard !shouldCancel() else{return nil}
        pairs.sort()
        guard !shouldCancel() else{return nil}
        searchRows=index;postings=PackedPostings(sorted:pairs);joinedPhrases=joined;vocabulary=words
        pairs.removeAll(keepingCapacity:false)
        guard !shouldCancel() else{return nil}
        // A single byte slab replaces thousands of per-word heap allocations.
        var compact=[SearchWord](),bytes=[UInt8](),starts=[Int]()
        compact.reserveCapacity(words.count)
        var buckets=Array(repeating:[String](),count:22)
        for (i,word) in words.enumerated() {
            if i % 64 == 0 && shouldCancel(){return nil}
            let utf8=word.utf8
            guard (3...21).contains(utf8.count),utf8.allSatisfy(Self.isASCIIWord) else{continue}
            buckets[utf8.count].append(word)
        }
        for length in buckets.indices {
            guard !shouldCancel() else{return nil}
            starts.append(compact.count)
            for word in buckets[length].sorted() {
                guard let start=UInt32(exactly:bytes.count),let n=UInt8(exactly:length) else{continue}
                compact.append(SearchWord(value:word,start:start,length:n))
                bytes.append(contentsOf:word.utf8)
            }
        }
        starts.append(compact.count)
        fuzzyWords=compact;fuzzyBytes=bytes;fuzzyStarts=starts
        guard !shouldCancel() else{return nil}
    }
    func available(upTo version:Int)->[Entry] {full.entries.filter{$0.v<=version}}
    func variants(for emoji:String)->[String] {
        let base=byEmoji[emoji]?.b ?? emoji
        guard byEmoji[base] != nil else{return []}
        return (variantIndex[base] ?? []).map(\.e)
    }
    func name(for emoji:String)->String {byEmoji[emoji]?.n ?? emoji}
    // Local casual/Roman-Hindi aliases augment the licensed CLDR keywords.
    static let aliases:[String:[String]]=[
        "😂":["lol","lmao","rofl","hasi","hasna","hansna","hahaha","lmfao"],
        "🤣":["lol","rofl","hahaha","hasi","meme"],
        "😭":["cry","rona","ro raha","ro rahi","dukh","sad"],
        "💀":["dead","ded","skull","meme","mar gaya"],
        "🔥":["fire","aag","lit","banger","kirrak"],
        "❤️":["love","pyaar","pyar","dil","heart"],
        "🙏":["please","shukriya","namaste","dua","prayer","thank you","salaam","salam","adaab","shukria","dhanyavaad"],
        "👍":["good","theek","haan","ok","thumbs up","sahi"],
        "👎":["no","nahi","nakko","bad","thumbs down"],
        "🤔":["think","soch","kya","hmm"],
        "😎":["cool","swag","nawab","stylish"],
        "🤝":["deal","dost","friend","handshake"],
        "🇮🇳":["india","bharat","hindustan","indian"],
        "🍛":["curry","biryani","biriyani","khaana","khana","food"],
        "☕":["chai","tea","coffee"],
        "😡":["gussa","angry","rage"],
        "🥳":["party","celebrate","mubarak"],
        "🫶":["love","pyaar","dil","heart hands"],
        "🤲":["dua","dua karo","prayer"],
        "☀️":["good morning","subah","sunshine"],
        "🌙":["good night","raat","shab bakhair"],
        "😴":["neend","so raha","so rahi","sleepy"],
        "🥱":["neend","sleepy","yawn"],
        "😅":["awkward","bach gaya","heehee"],
        "😜":["mazaak","masti","joking"],
        "🙄":["pakao","bore","ugh"],
        "🤦":["arre","arey","uff","face palm"],
        "🫂":["hug","jhappi","embrace"],
        "💪":["strong","taqat","zabardast"],
        "🎉":["congratulations","mubarak","celebration"],
        "🍗":["chicken","murgh"],
        "🍚":["chawal","rice"],
        "🥺":["please","plz","pwease","cute"],
        "😱":["shocked","dar","darr"],
        "😬":["awkward","cringe"],
        "😮‍💨":["relief","uff","sigh"],
        "💯":["perfect","solid","zabardast"],
        "🤌":["chef kiss","wah","kya baat"],
        "💔":["heartbreak","dil toot gaya","broken heart"],
        "🎂":["birthday","janamdin","salgirah"],
        "🫡":["respect","salute","salaam"],
        "🙌":["shabash","celebrate"],
        "👏":["shabash","taali","clap"],
        "🤫":["chup","shush","quiet"],
        "🤐":["khamosh","chup","secret"],
        "👀":["dekh","dekho","looking"],
        "🫣":["sharam","shy","peek"],
        "😋":["yum","tasty","mazedaar"],
        "🏠":["ghar","home"],
        "👋":["salaam","salam","hello","bye","milte hain"]
    ]
    private static func normalize(_ input:String)->String {
        let folded=input.folding(options:[.caseInsensitive,.diacriticInsensitive,.widthInsensitive],
                                 locale:Locale(identifier:"en_US_POSIX")).lowercased()
        var result="",space=false
        let alphabet=CharacterSet.alphanumerics
        for scalar in folded.unicodeScalars {
            if alphabet.contains(scalar) {
                if space && !result.isEmpty {result.append(" ")}
                result.unicodeScalars.append(scalar);space=false
            } else if !result.isEmpty {space=true}
        }
        return result
    }
    private static func isASCIIWord(_ byte:UInt8)->Bool {
        (byte>=97 && byte<=122) || (byte>=48 && byte<=57)
    }
    private static func trigrams(_ text:String)->Set<UInt32> {
        let bytes=Array(text.utf8)
        guard bytes.count>=3 else{return []}
        var keys=Set<UInt32>()
        for i in 0..<(bytes.count-2) where isASCIIWord(bytes[i]) && isASCIIWord(bytes[i+1]) && isASCIIWord(bytes[i+2]) {
            keys.insert(UInt32(bytes[i])<<16 | UInt32(bytes[i+1])<<8 | UInt32(bytes[i+2]))
        }
        return keys
    }
    /// Exact token-substring reference, with a rare-posting shortlist. The
    /// shortlist cannot remove a matching row: any match contains every
    /// query trigram, so the smallest posting can be verified by substring.
    /// Search order remains exact name/alias, prefix name/alias, other.
    func exactSearch(_ input:String,useIndex:Bool=true)->[String] {
        let q=Self.normalize(input)
        return exactNormalized(q,useIndex:useIndex)
    }
    private func exactNormalized(_ q:String,useIndex:Bool=true)->[String] {
        let tokens=q.split(separator:" ").map(String.init)
        guard !tokens.isEmpty else{return []}
        let explicitVariant=tokens.contains("skin") || tokens.contains("tone")
        var shortlist:Range<Int>?
        if useIndex && !explicitVariant && !postings.headers.isEmpty {
            for token in tokens {
                for key in Self.trigrams(token) {
                    guard let rows=postings.range(for:key) else{return []}
                    if let current=shortlist {
                        if rows.count<current.count {shortlist=rows}
                    } else {shortlist=rows}
                }
            }
        }
        var exact=[String](),prefix=[String](),other=[String]()
        func visit(_ row:SearchRow) {
            guard explicitVariant || row.base,
                  tokens.allSatisfy({row.haystack.contains($0)}) else{return}
            if row.name==q || row.aliases.contains(q) {exact.append(row.emoji)}
            else if row.name.hasPrefix(q) || row.aliases.contains(where:{$0.hasPrefix(q)}) {prefix.append(row.emoji)}
            else {other.append(row.emoji)}
        }
        if let shortlist {for i in shortlist {visit(searchRows[Int(postings.ids[i])])}}
        else {for row in searchRows {visit(row)}}
        return exact+prefix+other
    }
    // A single insertion, omission, substitution, or adjacent swap. Only
    // used for explicit emoji-picker fallback, never keyboard autocorrection.
    private static func editKind(_ a:[UInt8],_ b:ArraySlice<UInt8>)->Int? {
        let n=a.count,m=b.count,start=b.startIndex
        guard abs(n-m)<=1 else{return nil}
        if n==m {
            var first:Int?,second:Int?
            for i in 0..<n where a[i] != b[start+i] {
                if first==nil {first=i}
                else if second==nil {second=i}
                else{return nil}
            }
            guard let i=first else{return nil}
            if let j=second {return j==i+1 && a[i]==b[start+j] && a[j]==b[start+i] ? 0:nil}
            return 2
        }
        // Compare the common prefix, skip the one extra byte in the longer
        // word, then compare the suffix. Slice indices are not zero-based.
        let common=min(n,m)
        var i=0
        while i<common && a[i]==b[start+i] {i+=1}
        if n>m {
            return a[(i+1)...].elementsEqual(b[(start+i)...]) ? 1:nil
        }
        return b[(start+i+1)...].elementsEqual(a[i...]) ? 1:nil
    }
    /// Count packed payload only; excludes array capacity and process RSS.
    func packedSearchMetrics()->(keys:Int,rows:Int,wordCount:Int,payloadBytes:Int) {
        let words=fuzzyWords.count
        let postingsBytes=postings.headers.count*MemoryLayout<Posting>.stride + postings.ids.count*MemoryLayout<UInt16>.stride
        let fuzzyWordBytes=words*MemoryLayout<SearchWord>.stride + fuzzyBytes.count + fuzzyStarts.count*MemoryLayout<Int>.stride
        let bytes=postingsBytes + fuzzyWordBytes
        return (postings.headers.count,postings.ids.count,words,bytes)
    }
    private static func squashRuns(_ value:String,keep:Int)->String {
        var output="",previous:Character?,run=0
        func flush() {
            guard let previous,run>0 else{return}
            // Do not destroy an ordinary double letter in another word.
            let count=run>=3 ? min(run,keep):run
            for _ in 0..<count {output.append(previous)}
        }
        for c in value {
            if c==previous {run+=1}
            else {flush();previous=c;run=1}
        }
        flush();return output
    }
    func search(_ input:String)->[String] {
        guard input.utf8.count<=256 else{return []}
        let trimmed=input.trimmingCharacters(in:.whitespacesAndNewlines)
        if byEmoji[trimmed] != nil {return [trimmed]}
        let q=Self.normalize(trimmed)
        guard !q.isEmpty,q.count<=64 else{return []}
        var direct=exactNormalized(q)
        // A concatenated name/alias may already have literal keyword hits.
        // Retain those in their original order, and add the exact joined
        // phrase matches rather than letting one suppress the other.
        if !q.contains(" "),let ids=joinedPhrases[q] {
            var seen=Set(direct)
            for id in ids {
                let emoji=searchRows[Int(id)].emoji
                if seen.insert(emoji).inserted {direct.append(emoji)}
            }
        }
        if !direct.isEmpty {return direct}
        // Expressive repetition (pyaaar, nawaaab) is local search only.
        if q.range(of:#"(.)\1\1"#,options:.regularExpression) != nil {
            for keep in [2,1] {
                let short=Self.squashRuns(q,keep:keep)
                guard short != q else{continue}
                let found=exactNormalized(short)
                if !found.isEmpty {return Array(found.prefix(64))}
                if !short.contains(" "),let ids=joinedPhrases[short] {return Array(ids.prefix(64)).map{searchRows[Int($0)].emoji}}
            }
        }
        var tokens=q.split(separator:" ").map(String.init)
        guard tokens.count<=4 else{return hinglish[q] ?? []}
        let unknown=tokens.indices.filter{!vocabulary.contains(tokens[$0])}
        guard unknown.count==1,let i=unknown.first else{return hinglish[q] ?? []}
        let word=Array(tokens[i].utf8)
        guard (4...20).contains(word.count),word.allSatisfy(Self.isASCIIWord) else{return hinglish[q] ?? []}
        struct Offer {let kind:Int;let initialMismatch:Int;let word:String}
        var offers=[Offer]()
        let first=fuzzyStarts[word.count-1],last=fuzzyStarts[word.count+2]
        for proposal in fuzzyWords[first..<last] {
            let start=Int(proposal.start),end=start+Int(proposal.length)
            guard let kind=Self.editKind(word,fuzzyBytes[start..<end]) else{continue}
            offers.append(Offer(kind:kind,initialMismatch:word.first==fuzzyBytes[start] ? 0:1,word:proposal.value))
        }
        offers.sort {a,b in
            if a.kind != b.kind {return a.kind<b.kind}
            if a.initialMismatch != b.initialMismatch {return a.initialMismatch<b.initialMismatch}
            return a.word<b.word
        }
        var seen=Set<String>(),out=[String]()
        for offer in offers.prefix(12) {
            tokens[i]=offer.word
            for emoji in exactNormalized(tokens.joined(separator:" ")) where seen.insert(emoji).inserted {
                out.append(emoji);if out.count==64 {return out}
            }
        }
        return out.isEmpty ? (hinglish[q] ?? []) : out
    }
}
