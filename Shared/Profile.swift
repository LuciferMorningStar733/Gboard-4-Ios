import Foundation
import Combine

struct Profile: Codable, Equatable {
    var geometry:ImportedGeometry?
    var preferences:Options?
    var mine:Options?
    var shortcuts:[String:String]?
    var preset = HeightPreset.compact
    var customKeys: [String:KeyArrangement]? = nil
    var fine = 0.0
    var hapticStrength: Double?
    var theme: KeyboardTheme?
    var glassStrength: Double?
    var activeTheme: KeyboardTheme { theme ?? (glass ? .frost : .dark) }
    var amount: Double { glassStrength ?? 0.86 }
    var glass = true, correct = true, swipe = true, learn = true
    var pendingChoices:[String:String]?
    @discardableResult
    mutating func confirmChoice(_ literal:String,_ chosen:String)->String? {
        guard learn,Self.validFix(literal,chosen),!hasFoldedRejection(literal) else {return nil}
        if pendingChoices?[literal]==chosen {
            let removed=rememberFix(literal,chosen)
            pendingChoices?[literal]=nil
            return removed
        }
        if pendingChoices==nil || (pendingChoices?.count ?? 0)>=128 {pendingChoices=[:]}
        pendingChoices?[literal]=chosen
        return nil
    }
    var approvedFixes:[String:String]?
    static func validFix(_ typed:String,_ chosen:String) -> Bool {
        let from = typed.trimmingCharacters(in:.whitespaces)
        return allowed(from) && allowed(chosen) && from != chosen && from == from.lowercased()
            && chosen == chosen.lowercased() && from.range(of:"(.)\\1\\1",options:.regularExpression) == nil
    }
    @discardableResult
    mutating func rememberFix(_ typed:String,_ chosen:String)->String? {
        guard Self.validFix(typed,chosen) else { return nil }
        let literal = typed.trimmingCharacters(in:.whitespaces)
        var saved = approvedFixes ?? [:]
        guard saved.count < 128 || saved[literal] != nil else { return nil }
        saved[literal] = chosen
        approvedFixes = saved
        return rejected.removeValue(forKey:literal) != nil ? literal:nil
    }
    struct Override: Codable,Equatable {
        var replacement:String
        var count:Int
    }
    var swipeChoices:[String:Override]?
    mutating func choseSwipe(_ raw:String,_ new:String){
        let source=raw.lowercased(), target=new.lowercased()
        guard learn, Self.allowed(source),Self.allowed(target),source != target,
              !pins.contains(raw),!pins.contains(source) else {return}
        var choices=swipeChoices ?? [:]
        if choices.count>=128, choices[source]==nil,let victim=choices.min(by:{$0.value.count<$1.value.count})?.key {
            choices[victim]=nil
        }
        let old=choices[source]
        let n=old?.replacement==target ? (old?.count ?? 0):0
        choices[source]=Override(replacement:target,count:min(255,n+1))
        swipeChoices=choices
    }
    func overrideForSwipe(_ raw:String)->String? {
        guard learn,!pins.contains(raw),!pins.contains(raw.lowercased()),
              let pick=swipeChoices?[raw.lowercased()],pick.count>=2,
              !rejectionCorrections(for:raw).contains(where:{$0.lowercased()==pick.replacement}) else {return nil}
        return pick.replacement
    }
    var words: [String:Int] = [:]
    var pins = Set<String>()
    var rejected: [String:String] = [:]

    // The stored dictionary retains exact typed spelling (including case).
    // Native ranking folds ASCII keys; all surviving variants form one group.
    func rejectionCorrections(for word:String)->[String] {
        guard Self.allowed(word) else{return []}
        let folded=word.lowercased()
        return rejected.compactMap { key,value in
            Self.allowed(key) && key.lowercased()==folded ? value:nil
        }.sorted()
    }
    func hasFoldedRejection(_ word:String)->Bool {
        guard Self.allowed(word) else{return false}
        if rejected.isEmpty{return false}
        let folded=word.lowercased()
        if rejected[word] != nil || rejected[folded] != nil{return true}
        return rejected.keys.contains{Self.allowed($0) && $0.lowercased()==folded}
    }
    // Updating an existing explicit choice remains possible at capacity.
    @discardableResult
    mutating func recordRejectedCorrection(_ word:String,_ correction:String)->Bool {
        guard learn,Self.allowed(word),correction.count<=32,!correction.utf8.contains(0),
              rejected.count<512 || rejected[word] != nil,
              rejected[word] != correction else{return false}
        rejected[word]=correction
        return true
    }
    var pairs: [String:Int] = [:]

    // Native personal entries are casefolded. Select one deterministic
    // spelling per key: explicit pins beat unpinned variants, then usage
    // frequency, then stable spelling order. Both live and restored engines
    // derive their saturated boost from exactly the same profile count.
    struct NativePersonalEntry:Equatable {
        let word:String
        let pinned:Bool
        let observations:Int
        var acceptance:Int { min(7,max(1,observations-2)) }
        func precedes(_ old:NativePersonalEntry)->Bool {
            if pinned != old.pinned {return pinned}
            if observations != old.observations {return observations>old.observations}
            return word<old.word
        }
        // Once the native acceptance saturates, further counts with the same
        // spelling/pin do not require a mutation or a ranking invalidation.
        func sameNativeState(as old:NativePersonalEntry?)->Bool {
            guard let old else{return false}
            return word==old.word && pinned==old.pinned && acceptance==old.acceptance
        }
    }
    private func nativeEntry(_ word:String,_ count:Int)->NativePersonalEntry? {
        let pinned=pins.contains(word)
        guard (pinned || count>=3),Self.allowed(word) else{return nil}
        return NativePersonalEntry(word:word,pinned:pinned,observations:count)
    }
    func nativePersonalEntries()->[NativePersonalEntry] {
        var entries=[String:NativePersonalEntry]()
        for (word,count) in words {
            guard let entry=nativeEntry(word,count) else{continue}
            let key=word.lowercased()
            if entries[key].map({entry.precedes($0)}) != false {entries[key]=entry}
        }
        return entries.keys.sorted().compactMap{entries[$0]}
    }
    // Called after observe. One bounded folded-key scan compares the old
    // and new canonical state; unchanged/saturated single states and
    // below-threshold observations avoid a queued native update.
    func changedNativePersonalEntry(for word:String,previousCount:Int?)->NativePersonalEntry? {
        guard let count=words[word],count != previousCount,nativeEntry(word,count) != nil else{return nil}
        let key=word.lowercased()
        var before:NativePersonalEntry?,after:NativePersonalEntry?
        for (variant,n) in words where variant.lowercased()==key {
            if let entry=nativeEntry(variant,n),after.map({entry.precedes($0)}) != false{after=entry}
            let prior=variant==word ? previousCount : n
            if let prior,let entry=nativeEntry(variant,prior),before.map({entry.precedes($0)}) != false{before=entry}
        }
        guard let after,!after.sameNativeState(as:before) else{return nil}
        return after
    }

    static func allowed(_ s: String) -> Bool {
        (2...28).contains(s.count) && s.allSatisfy { $0.isASCII && $0.isLetter }
    }
    @discardableResult
    mutating func observe(_ word:String, after prev:String, explicit:Bool = false) -> String? {
        guard learn, Self.allowed(word) else { return nil }
        var evicted:String?
        if words.count >= 512, words[word] == nil,
           let victim = words.filter({ !pins.contains($0.key) }).min(by: { $0.value < $1.value })?.key {
            // Eviction of an implicit frequency entry is not a request to
            // forget an explicit rejected correction or reviewed swipe.
            // Those are separately bounded stores. Only remove the word and
            // its learned pair counts; explicit deletion still uses remove.
            words[victim]=nil
            pairs = pairs.filter { !$0.key.hasSuffix(" " + victim) && !$0.key.hasPrefix(victim.lowercased()+" ") }
            evicted=victim
        }
        if words.count < 512 || words[word] != nil {
            words[word] = min(255,(words[word] ?? 0) + (explicit ? 3 : 1))
        }
        if Self.allowed(prev) {
            let key = prev.lowercased() + " " + word
            if pairs.count >= 768 && pairs[key] == nil, let victim = pairs.min(by: { $0.value < $1.value })?.key {
                pairs.removeValue(forKey:victim)
            }
            pairs[key] = min(255,(pairs[key] ?? 0)+1)
        }
        return evicted
    }
    mutating func remove(_ word:String) {
        swipeChoices=swipeChoices?.filter{$0.key != word.lowercased() && $0.value.replacement != word.lowercased()}
        words[word] = nil
        pins.remove(word)
        rejected[word] = nil
        pairs = pairs.filter { !$0.key.hasSuffix(" " + word) && !$0.key.hasPrefix(word.lowercased()+" ") }
    }
    // Settings/appearance restores must not alter any local language
    // history or explicit choices. Keep this inventory in one place.
    mutating func retainPersonalState(from old:Profile) {
        words=old.words; pairs=old.pairs; pins=old.pins; rejected=old.rejected
        approvedFixes=old.approvedFixes; pendingChoices=old.pendingChoices
        swipeChoices=old.swipeChoices; shortcuts=old.shortcuts
    }
    mutating func clear() {
        swipeChoices=nil
        pendingChoices=nil
        approvedFixes = nil
        words.removeAll()
        pins.removeAll()
        pairs.removeAll()
        rejected.removeAll()
    }
    func next(_ previous:String) -> [String] {
        let prefix = previous.lowercased()+" "
        return pairs.filter { $0.key.hasPrefix(prefix) && $0.value >= 2 }
            .sorted { $0.value > $1.value }.prefix(3).map { String($0.key.dropFirst(prefix.count)) }
    }
}

// Only the bounded language snapshot can be shared. UI preferences,
 // credentials and clipboard are outside this snapshot.
final class LocalProfile: ObservableObject {
    private let learningFile:URL?
    private static let writer=DispatchQueue(label:"synapse.personal.disk",qos:.utility)
    private struct Memory:Codable,Equatable {
        var words:[String:Int],pairs:[String:Int],rejected:[String:String],pins:Set<String>
        var choices:[String:Profile.Override]?
        init(_ p:Profile){
            words=p.words;pairs=p.pairs;rejected=p.rejected;pins=p.pins;choices=p.swipeChoices
        }
        func apply(to p:inout Profile){
            p.words=words;p.pairs=pairs;p.rejected=rejected;p.pins=pins;p.swipeChoices=choices
        }
    }
    private let store: UserDefaults
    private static let key = "gb.profile.v3"
    // Preserve layout separately from rapidly changing language data.
    // A suspended controller can be reused after another instance edited it.
    private let file: URL?
    private static func appearance(_ p:Profile) -> Profile {
        var copy=p
        copy.clear()
        copy.shortcuts=nil
        return copy
    }
    private static let sizeKey = "synapse.height.v1"
    private struct SavedSize: Codable {
        let preset: HeightPreset
        let fine: Double
    }
    private var reloading = false
    func reload() {
        reloading = true
        defer { reloading = false }
        var next = store.data(forKey:Self.key).flatMap { try? JSONDecoder().decode(Profile.self,from:$0) } ?? value
        if let file, let data=try? Data(contentsOf:file),
           var saved=try? JSONDecoder().decode(Profile.self,from:data) {
            saved.retainPersonalState(from:next)
            next=saved
        }
        // A second controller can save an older appearance while learning.
        // Only a size edit updates the independent height preference.
        if let data=store.data(forKey:Self.sizeKey),
           let size=try? JSONDecoder().decode(SavedSize.self,from:data),
           (224...344).contains(Double(size.preset.baseHeightPt)+size.fine) {
            next.preset=size.preset
            next.fine=size.fine
        }
        if let url=learningFile {
            Self.writer.sync {
                if let bytes=try? Data(contentsOf:url),bytes.count<512*1024,
                   let snapshot=try? JSONDecoder().decode(Memory.self,from:bytes){snapshot.apply(to:&next)}
            }
        }
        if next != value { value=next }
    }
    private var foldedRejectedKeys=Set<String>()
    func hasRejection(_ word:String)->Bool {
        !foldedRejectedKeys.isEmpty && foldedRejectedKeys.contains(word.lowercased())
    }
    @Published var value: Profile {
        didSet {
            if oldValue.rejected != value.rejected {
                foldedRejectedKeys=Set(value.rejected.keys.filter(Profile.allowed).map{$0.lowercased()})
            }
            if !reloading, oldValue.preset != value.preset || oldValue.fine != value.fine,
               let data=try? JSONEncoder().encode(SavedSize(preset:value.preset,fine:value.fine)) {
                store.set(data,forKey:Self.sizeKey)
            }
            if !reloading,let url=learningFile,Memory(oldValue) != Memory(value){
                let snapshot=Memory(value)
                Self.writer.async {
                    guard let bytes=try? JSONEncoder().encode(snapshot),bytes.count<512*1024 else {return}
                    try? bytes.write(to:url,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
                }
            }
            if let file, Self.appearance(oldValue) != Self.appearance(value),
               let data=try? JSONEncoder().encode(Self.appearance(value)) {
                try? data.write(to:file,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            }
            if let data = try? JSONEncoder().encode(value) { store.set(data,forKey:Self.key) }
        }
    }
    init(_ store:UserDefaults = .standard, snapshot:URL? = nil) {
        let folder = try? FileManager.default.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true)
        if store === UserDefaults.standard {
            let group=FileManager.default.containerURL(forSecurityApplicationGroupIdentifier:"group.com.local.synapse")
            learningFile=(group ?? folder)?.appendingPathComponent("SynapseLearning-v1.json")
        }else{learningFile=snapshot?.appendingPathExtension("learning")}
        file = snapshot ?? (store === UserDefaults.standard ? folder?.appendingPathComponent("Appearance-v1.json") : nil)
        self.store = store
        value = store.data(forKey:Self.key).flatMap { try? JSONDecoder().decode(Profile.self,from:$0) } ?? Profile()
        foldedRejectedKeys=Set(value.rejected.keys.filter(Profile.allowed).map{$0.lowercased()})
        reload()
    }
    func encoded() -> String {
        guard let data = try? JSONEncoder().encode(value) else { return "" }
        return "GB3-" + data.base64EncodedString()
    }
    private func decodedProfile(_ code:String)->Profile? {
        if code.hasPrefix("GBFit-"),code.count<1024,
           let bytes=Data(base64Encoded:String(code.dropFirst(6))),
           let geometry=try? JSONDecoder().decode(ImportedGeometry.self,from:bytes),geometry.valid {
            var fitted=value
            fitted.fit(geometry)
            return fitted
        }
        guard code.hasPrefix("GB3-"), code.utf8.count < 200000,
              let data = Data(base64Encoded:String(code.dropFirst(4))),
              let p = try? JSONDecoder().decode(Profile.self, from:data),
              p.geometry?.valid != false,p.options.valid, p.mine?.valid != false, p.expansionValid,
              (p.approvedFixes ?? [:]).count <= 128,
              (p.approvedFixes ?? [:]).allSatisfy({ Profile.validFix($0.key,$0.value) }),
              (p.pendingChoices ?? [:]).count <= 128,
              (p.pendingChoices ?? [:]).allSatisfy({ Profile.validFix($0.key,$0.value) }),
              (0...1).contains(p.amount),
              (0...1).contains(p.hapticStrength ?? 0.6),
              (-88...96).contains(p.fine), p.validLayouts(LayoutSpec.loadBundled()), p.words.count <= 512, p.pairs.count <= 768,
              (p.swipeChoices ?? [:]).count<=128,
              (p.swipeChoices ?? [:]).allSatisfy({Profile.allowed($0.key) && Profile.allowed($0.value.replacement) && (1...255).contains($0.value.count)}),
              p.rejected.count <= 512, p.pins.isSubset(of:Set(p.words.keys)),
              p.words.keys.allSatisfy(Profile.allowed), p.words.values.allSatisfy({ (1...255).contains($0) }),
              p.pairs.keys.allSatisfy({ $0.components(separatedBy:" ").count == 2 && $0.components(separatedBy:" ").allSatisfy(Profile.allowed) }),
              p.pairs.values.allSatisfy({ (1...255).contains($0) }),
              p.rejected.allSatisfy({ Profile.allowed($0.key) && $0.value.count <= 32 }) else { return nil }
        return p
    }
    // Explicit Copy/Import Profile still replaces the receiving profile.
    @discardableResult func restore(_ code:String)->Bool {
        guard let next=decodedProfile(code) else{return false}
        value=next
        return true
    }
    // A settings-only file is validated then merged BEFORE publication.
    // Never publish or asynchronously persist a transient empty/replaced
    // learning snapshot, and never import another profile's private state.
    @discardableResult func restoreSettings(_ code:String)->Bool {
        guard var next=decodedProfile(code) else{return false}
        next.retainPersonalState(from:value)
        value=next
        return true
    }
}

struct CursorStamp: Equatable {
    let id: UUID
    let before: String
    let after: String?
    func appending(_ text:String) -> CursorStamp {
        CursorStamp(id:id,before:String((before+text).suffix(96)),after:after)
    }
    func compoundTail(_ token:String)->Bool {
        guard !token.isEmpty,before.hasSuffix(token),after?.isEmpty != false else {return false}
        let prefix=before.dropLast(token.count)
        guard prefix.last=="-" else {return false}
        let head=prefix.dropLast().split(whereSeparator:{$0.isWhitespace}).last
        return head.map { $0.count>=2 && $0.allSatisfy({$0.isLetter}) } == true
    }
    func permits(_ token:String) -> Bool {
        guard !token.isEmpty, before.hasSuffix(token), after?.first?.isLetter != true,
              after?.first?.isNumber != true else { return false }
        let prefix = before.dropLast(token.count)
        return (prefix.isEmpty || prefix.last?.isWhitespace == true) &&
            (after?.isEmpty != false || after?.first?.isWhitespace == true)
    }
}
