import Foundation
import CoreGraphics

public struct SuggestionItem: Equatable, Identifiable {
    public let id = UUID()
    public let word: String
    public let score: Float
    public let autoApply: Bool
    // Only an explicit tap may replace more than the current token.
    var replacesSuffix:String? = nil
    // A manual current-token split; never part of automatic ranking/learning.
    var isGapSeam=false
}

public struct UndoRecord: Equatable {
    public let originalTyped: String
    public let appliedWord: String
    public let trailingSeparator: String
    public let contextFingerprint: String
    var manualGapSeam=false
}

/// Thread-safe Swift wrapper around the C++17 offline typing engine.
/// Automatically loads bundled `lexicon_en_in.tsv` (English + en-IN + Hinglish + Techie + Slang).
public final class OfflineEngineWrapper {
    private var handle: OpaquePointer?
    private let queue = DispatchQueue(label: "com.local.glassboard.engine", qos: .userInteractive)

    private let preparation = DispatchGroup()
    private let revisionLock = NSLock()
    private var latest:UInt64 = 0
    // One revision only. A space can arrive after ranking but before the
    // main queue has displayed its result. Consume it without a queue hop.
    private var readyItem:(String,String,[CGPoint],SuggestionItem)?
    private func invalidateRanking() {
        revisionLock.lock()
        readyItem=nil
        latest &+= 1
        revisionLock.unlock()
    }
    // Host policy/identity invalidation is not a model mutation, but its
    // pending automatic/visible result must never survive the old field.
    func cancelPendingRanking() { invalidateRanking() }
    // The native suggest/decode methods are const. Let a completed token
    // read the engine concurrently with a gesture, but never with a mutation.
    // A pending profile or layout change invalidates any previous ranking.
    private let mutationGate = NSLock()
    // Embedded NUL would turn a Swift string into a different C string.
    // Keep the raw host text, and do not rank/train on a truncated prefix.
    private static func bridgeSafe(_ text:String)->Bool {
        text.utf8.count<=4096 && !text.utf8.contains(0)
    }
    func boundaryCandidate(token:String,previous:String,points:[CGPoint]=[]) -> SuggestionItem? {
        guard !token.isEmpty, token.utf8.count<=28,Self.bridgeSafe(token),Self.bridgeSafe(previous),
              preparation.wait(timeout:.now()) == .success else {return nil}
        revisionLock.lock()
        latest &+= 1
        let cached=readyItem
        readyItem=nil
        revisionLock.unlock()
        if let saved=cached, saved.0==token, saved.1==previous, saved.2==points {
            return saved.3.autoApply ? saved.3 : nil
        }
        guard mutationGate.try() else {return nil}
        defer {mutationGate.unlock()}
        guard preparation.wait(timeout:.now()) == .success else {return nil}
        // Use exactly the same ranking width as the asynchronous worker.
        // Some competing completions are only evaluated at width three;
        // a width-one fallback can silently commit a word the warmed
        // suggestion strip would correctly leave for explicit review.
        guard let h=handle else {return nil}
        var item=GBCandidate()
        let samples=points.map { GBPoint(x:Float($0.x),y:Float($0.y)) }
        let count=samples.withUnsafeBufferPointer { ptr in
            gb_engine_boundary_candidate(h,token,previous,ptr.baseAddress,ptr.count,&item)
        }
        guard count==1,item.auto_apply else {return nil}
        let word=withUnsafePointer(to:&item.word) { ptr in
            ptr.withMemoryRebound(to:CChar.self,capacity:64){String(cString:$0)}
        }
        return SuggestionItem(word:word,score:item.score,autoApply:true)
    }

    public init(lexiconPath: String? = nil) {
        let resolvedPath = lexiconPath ?? Self.defaultBundledLexiconPath()
        queue.async(group:preparation) { [weak self] in
            guard let self else { return }
            if let path = resolvedPath {
                self.handle = gb_engine_create(path)
            } else {
                self.handle = gb_engine_create(nil)
            }
        }
    }

    private static func defaultBundledLexiconPath() -> String? {
        for bundle in [Bundle.main, Bundle(for: OfflineEngineWrapper.self)] {
            if let path = bundle.path(forResource: "lexicon_en_in", ofType: "tsv") {
                return path
            }
        }
        // The app and hosted tests share the embedded extension's immutable data.
        if let root=Bundle.main.builtInPlugInsURL {
            let url=root.appendingPathComponent("GlassBoardKeyboard.appex").appendingPathComponent("lexicon_en_in.tsv")
            if FileManager.default.fileExists(atPath:url.path) {return url.path}
        }
        return nil
    }

    func trimMemory() {
        queue.async { [weak self] in
            guard let self, let h=self.handle else {return}
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_trim_memory(h)
        }
    }

    deinit {
        if let h = handle { gb_engine_destroy(h) }
    }

    func configure(_ profile:Profile) {
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_clear_personal_words(h)
            gb_engine_set_mixed_swipe(h,profile.options.mixed != false)
            gb_engine_set_flags(h,true,true,true)
            if profile.options.mixed != false {
                for word in MixedWords.words {gb_engine_add_seed_word(h,word,MixedWords.ordinarySeeds.contains(word))}
            }
            for entry in profile.nativePersonalEntries() {
                gb_engine_set_personal_word_state(h,entry.word,entry.pinned,Int32(entry.acceptance))
            }
            for (word,change) in profile.rejected where Self.bridgeSafe(word) && Self.bridgeSafe(change) { gb_engine_record_rejection(h,word,change) }
            gb_engine_set_flags(h,profile.correct,profile.swipe,profile.learn)
        }
    }

    public func setFlags(autocorrect: Bool, swipe: Bool, learning: Bool) {
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_set_flags(h, autocorrect, swipe, learning)
        }
    }

    public func addPersonalWord(_ word: String, pinned: Bool = false) {
        guard Self.bridgeSafe(word) else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_add_personal_word(h, word, pinned)
        }
    }

    // One queued mutation, identical to profile restoration, not an
    // additional process-local acceptance counter.
    func updateLearnedWord(_ entry:Profile.NativePersonalEntry) {
        guard Self.bridgeSafe(entry.word) else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self,let h=self.handle else{return}
            self.mutationGate.lock()
            defer {self.mutationGate.unlock()}
            gb_engine_set_personal_word_state(h,entry.word,entry.pinned,Int32(entry.acceptance))
        }
    }

    // Eviction of an implicitly learned mixed seed restores its original
    // built-in status rather than deleting the seed or retaining user boosts.
    func evictLearnedWord(_ word:String,restoreSeed:String?,ordinary:Bool) {
        guard Self.bridgeSafe(word),restoreSeed.map({Self.bridgeSafe($0)}) != false else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self,let h=self.handle else{return}
            self.mutationGate.lock()
            defer {self.mutationGate.unlock()}
            gb_engine_remove_personal_word(h,word)
            if let seed=restoreSeed {gb_engine_add_seed_word(h,seed,ordinary)}
        }
    }

    public func removePersonalWord(_ word: String) {
        guard Self.bridgeSafe(word) else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_remove_personal_word(h, word)
        }
    }

    public func clearPersonalWords() {
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_clear_personal_words(h)
        }
    }

    // Serialize the complete persisted folded group in a single native
    // mutation. No rank read can observe an intermediate clear/reinsert.
    func replaceRejections(typed:String,corrections:[String]) {
        guard Profile.allowed(typed), Self.bridgeSafe(typed), corrections.count<=512 else{return}
        var packed=[UInt8]()
        for value in corrections where Self.bridgeSafe(value) {
            packed.append(contentsOf:value.utf8)
            packed.append(0)
        }
        invalidateRanking()
        queue.async(group:preparation) { [weak self, packed] in
            guard let self,let h=self.handle else{return}
            self.mutationGate.lock()
            defer {self.mutationGate.unlock()}
            typed.withCString { key in
                packed.withUnsafeBytes { bytes in
                    gb_engine_replace_rejections(h,key,bytes.baseAddress?.assumingMemoryBound(to:CChar.self),bytes.count)
                }
            }
        }
    }

    public func recordRejection(typed: String, rejectedCorrection: String) {
        guard Self.bridgeSafe(typed),Self.bridgeSafe(rejectedCorrection) else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_record_rejection(h, typed, rejectedCorrection)
        }
    }

    public func recordAcceptance(_ word: String) {
        guard Self.bridgeSafe(word) else{return}
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            gb_engine_record_acceptance(h, word)
        }
    }

    public func isProtectedToken(_ token: String) -> Bool {
        !Self.bridgeSafe(token) || gb_engine_is_protected_token(token)
    }

    public func suggestSync(token: String, prevWord: String = "", maxOut: Int = 3, points:[CGPoint]=[]) -> [SuggestionItem] {
        queue.sync { rankReadOnly(token:token, prevWord:prevWord, maxOut:maxOut, points:points) }
    }

    private func rankReadOnly(token:String, prevWord:String, maxOut:Int, points:[CGPoint]=[]) -> [SuggestionItem] {
            guard (1...64).contains(maxOut), Self.bridgeSafe(token),Self.bridgeSafe(prevWord),let h = handle, !token.isEmpty || !prevWord.isEmpty else { return [] }
            var buffer = Array(repeating: GBCandidate(), count: maxOut)
            let samples = points.map { GBPoint(x:Float($0.x),y:Float($0.y)) }
            let count = samples.withUnsafeBufferPointer { ptr in
                gb_engine_suggest_taps(h,token,prevWord,ptr.baseAddress,ptr.count,&buffer,maxOut)
            }
            return (0..<count).map { idx in
                var c = buffer[idx]
                let word = withUnsafePointer(to: &c.word) { ptr in
                    ptr.withMemoryRebound(to: CChar.self, capacity: 64) { String(cString: $0) }
                }
                return SuggestionItem(word: word, score: c.score, autoApply: c.auto_apply)
            }
    }

    private func rankGapSeam(token:String,prevWord:String,points:[CGPoint],mask:UInt32)->SuggestionItem? {
        guard token.utf8.count==points.count,(5...25).contains(points.count),
              mask.nonzeroBitCount>0,mask.nonzeroBitCount<=2,
              Self.bridgeSafe(token),Self.bridgeSafe(prevWord),let h=handle else{return nil}
        let samples=points.map{GBPoint(x:Float($0.x),y:Float($0.y))}
        var c=GBCandidate()
        let count=samples.withUnsafeBufferPointer { ptr in
            gb_engine_gap_seam_suggestion(h,token,prevWord,ptr.baseAddress,ptr.count,mask,&c)
        }
        guard count==1,!c.auto_apply else{return nil}
        let word=withUnsafePointer(to:&c.word) { ptr in
            ptr.withMemoryRebound(to:CChar.self,capacity:64){String(cString:$0)}
        }
        var item=SuggestionItem(word:word,score:c.score,autoApply:false)
        item.isGapSeam=true
        return item
    }

    #if DEBUG
    // Worker-owned, one-shot gate to reproduce the interval between a
    // complete single-token rank and the optional cross-space manual rank.
    private var beforeNextJoinForTest:(DispatchSemaphore,DispatchSemaphore)?
    private var beforeNextGapSeamForTest:(DispatchSemaphore,DispatchSemaphore)?
    func holdWorkerForTest(_ gate:DispatchSemaphore) {
        queue.async { _ = gate.wait(timeout:.now() + .seconds(1)) }
    }
    func holdNextJoinForTest(entered:DispatchSemaphore,release:DispatchSemaphore) {
        queue.async { [weak self] in self?.beforeNextJoinForTest=(entered,release) }
    }
    func holdNextGapSeamForTest(entered:DispatchSemaphore,release:DispatchSemaphore) {
        queue.async { [weak self] in self?.beforeNextGapSeamForTest=(entered,release) }
    }
    func hasReadyBoundaryForTest(token:String,previous:String,points:[CGPoint]=[])->Bool {
        revisionLock.lock()
        defer {revisionLock.unlock()}
        guard let saved=readyItem else{return false}
        return saved.0==token && saved.1==previous && saved.2==points
    }
    #endif

    private func isCurrentRanking(_ ticket:UInt64)->Bool {
        revisionLock.lock()
        defer {revisionLock.unlock()}
        return latest==ticket
    }
    public func suggestAsync(token: String, prevWord: String = "", points:[CGPoint] = [], joinLeft:String? = nil, gapSeamMask:UInt32 = 0, completion: @escaping ([SuggestionItem]) -> Void) {
        revisionLock.lock()
        latest &+= 1
        readyItem=nil
        let ticket = latest
        revisionLock.unlock()
        // Drop superseded tickets on the serial queue without delaying the final tap.
        queue.async { [weak self] in
            guard let self else { return }
            guard self.isCurrentRanking(ticket) else {return}
            var items = self.rankReadOnly(token: token, prevWord: prevWord, maxOut: 3, points:points)
            // A completed single-token rank already has the exact width-three
            // automatic decision. A joined-word result can only be appended as
            // a manual choice. Publish the primary decision before that extra
            // native lookup, so an arriving space need not rank the same token
            // again or wait for the manual suggestion.
            self.revisionLock.lock()
            let currentBeforeJoin=self.latest==ticket
            if currentBeforeJoin, !token.isEmpty, let first=items.first {
                self.readyItem=(token,prevWord,points,first)
            }
            self.revisionLock.unlock()
            guard currentBeforeJoin else {return}
            if let left=joinLeft, !token.isEmpty, left.count>=2, token.count>=2 {
                #if DEBUG
                if let gate=self.beforeNextJoinForTest {
                    self.beforeNextJoinForTest=nil
                    gate.0.signal()
                    _ = gate.1.wait(timeout:.now() + .seconds(2))
                }
                #endif
                // A space or a newer touch can consume/invalidate the primary
                // decision while the optional stage is about to start.
                guard self.isCurrentRanking(ticket) else{return}
                let span=left+" "+token
                if var joined=self.rankReadOnly(token:span,prevWord:"",maxOut:1).first,
                   !joined.autoApply, joined.word != span, !joined.word.contains(" "),
                   !items.contains(where:{$0.word==joined.word}) {
                    joined.replacesSuffix=span
                    items.append(joined)
                }
            }
            // Extra seam lookup only on marked, untranslated letter traces
            // after the canonical boundary cache was published. Never
            // make it the primary cache entry or override a cross-space offer.
            if gapSeamMask != 0,!items.contains(where:{$0.replacesSuffix != nil}),
               items.first?.autoApply != true,self.isCurrentRanking(ticket) {
                #if DEBUG
                if let gate=self.beforeNextGapSeamForTest {
                    self.beforeNextGapSeamForTest=nil
                    gate.0.signal()
                    _ = gate.1.wait(timeout:.now() + .seconds(2))
                }
                #endif
                guard self.isCurrentRanking(ticket) else{return}
                if let seam=self.rankGapSeam(token:token,prevWord:prevWord,points:points,mask:gapSeamMask),
                   !items.contains(where:{$0.word==seam.word}) {
                    items.append(seam)
                }
            }
            self.revisionLock.lock()
            let current=self.latest==ticket
            // Preserve the previous join-only/manual cache behavior when the
            // primary returned no candidate. Never republish a consumed ticket.
            if current, case nil = self.readyItem, !token.isEmpty, let first=items.first(where:{!$0.isGapSeam}) {
                self.readyItem=(token,prevWord,points,first)
            }
            self.revisionLock.unlock()
            guard current else {return}
            // A callback can sit on Main even after a newer key has arrived.
            // Never dispatch its obsolete candidate presentation at all.
            let rankedItems=items
            DispatchQueue.main.async { [weak self] in
                guard let self,self.isCurrentRanking(ticket) else {return}
                completion(rankedItems)
            }
        }
    }

    public func decodeSwipeSync(points: [CGPoint], durationMs: Double, prevWord: String = "", maxOut: Int = 3, times:[Double]=[], aspect:Float=0, route:((UInt32)->Void)?=nil) -> [SuggestionItem] {
        queue.sync {
            guard (1...64).contains(maxOut), (3...2048).contains(points.count), Self.bridgeSafe(prevWord),let h = handle else { return [] }
            let gbPts = points.map { GBPoint(x: Float($0.x), y: Float($0.y)) }
            var buffer = Array(repeating: GBCandidate(), count: maxOut)
            let count = gbPts.withUnsafeBufferPointer { ptr in
                times.withUnsafeBufferPointer { clock in
                    gb_engine_decode_timed(h,ptr.baseAddress,ptr.count,durationMs,
                        clock.count==ptr.count ? clock.baseAddress : nil,aspect,prevWord,&buffer,maxOut)
                }
            }
            route?(gb_last_route())
            return (0..<count).map { idx in
                var c = buffer[idx]
                let word = withUnsafePointer(to: &c.word) { ptr in
                    ptr.withMemoryRebound(to: CChar.self, capacity: 64) { String(cString: $0) }
                }
                return SuggestionItem(word: word, score: c.score, autoApply: c.auto_apply)
            }
        }
    }
}

extension OfflineEngineWrapper {
    func setLetterCenters(_ keys:[KeySpec]) {
        invalidateRanking()
        let points = keys.filter { $0.id.hasPrefix("char_") }
            .sorted { $0.id < $1.id }
            .map { GBPoint(x:Float($0.cx),y:Float($0.cy)) }
        guard points.count == 26 else { return }
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            self.mutationGate.lock()
            defer { self.mutationGate.unlock() }
            points.withUnsafeBufferPointer { gb_engine_set_centers(h,$0.baseAddress,$0.count) }
        }
    }
}
