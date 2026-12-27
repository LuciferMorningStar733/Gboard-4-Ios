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
               let bytes=try? Data(contentsOf:url),
               let catalog=try? JSONDecoder().decode(Catalog.self,from:bytes) {return catalog}
        }
        // The legacy quick categories remain usable if the resource is missing.
        return Catalog(version:"unavailable",groups:[],entries:[])
    }
    static let supportedVersion:Int = {
        if #available(iOS 26.4, *) {return 170}
        if #available(iOS 18.4, *) {return 160}
        return 151
    }()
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
    /// Owned by the visible emoji drawer, not retained by the extension.
    /// Loading and index construction are performed off the main thread.
    convenience init(version:Int = UnicodeEmojiLibrary.supportedVersion) {
        // Synchronous construction is used by deterministic catalogue tests.
        // The interactive drawer uses the cancellable factory below.
        self.init(catalog:Self.loadCatalog(),version:version,shouldCancel:{false})!
    }
    static func loadForDrawer(version:Int = UnicodeEmojiLibrary.supportedVersion,
                              shouldCancel:@Sendable ()->Bool)->UnicodeEmojiLibrary? {
        guard !shouldCancel() else{return nil}
        let catalog=Self.loadCatalog()
        return UnicodeEmojiLibrary(catalog:catalog,version:version,shouldCancel:shouldCancel)
    }
    private init?(catalog:Catalog,version:Int,shouldCancel:@Sendable ()->Bool) {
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
        var index=[SearchRow]();index.reserveCapacity(available.count)
        for (offset,entry) in available.enumerated(){
            if offset % 64 == 0 && shouldCancel(){return nil}
            let aliases=(Self.aliases[entry.e] ?? []).map{$0.lowercased()}
            index.append(SearchRow(emoji:entry.e,haystack:(entry.n+" "+entry.k+" "+aliases.joined(separator:" ")).lowercased(),base:baseSet.contains(entry.e),name:entry.n.lowercased(),aliases:aliases))
        }
        guard !shouldCancel() else{return nil}
        searchRows=index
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
        "🙏":["please","shukriya","namaste","dua","prayer","thank you"],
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
        "🫶":["love","pyaar","dil","heart hands"]
    ]
    func search(_ input:String)->[String] {
        let q=input.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else{return []}
        if byEmoji[q] != nil {return [q]}
        let tokens=q.split(separator:" ").map(String.init)
        let explicitVariant=q.contains("skin") || q.contains("tone")
        var exact=[String](),prefix=[String](),other=[String]()
        for row in searchRows where explicitVariant || row.base {
            guard tokens.allSatisfy({row.haystack.contains($0)}) else {continue}
            if row.name==q || row.aliases.contains(q) {exact.append(row.emoji)}
            else if row.name.hasPrefix(q) || row.aliases.contains(where:{$0.hasPrefix(q)}) {prefix.append(row.emoji)}
            else {other.append(row.emoji)}
        }
        return exact+prefix+other
    }
}
