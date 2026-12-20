import Foundation
import CoreGraphics

public struct SuggestionItem: Equatable, Identifiable {
    public let id = UUID()
    public let word: String
    public let score: Float
    public let autoApply: Bool
}

public struct UndoRecord: Equatable {
    public let originalTyped: String
    public let appliedWord: String
    public let trailingSeparator: String
    public let contextFingerprint: String
}

/// Thread-safe Swift wrapper around the C++17 76k-word SymSpell + SHARK2 engine.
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
    private final class BoundaryResult: @unchecked Sendable {
        let ready = DispatchSemaphore(value:0)
        var item: SuggestionItem?
    }
    // Never queue the main thread behind cold dictionary load or template rebuilds.
    func boundaryCandidate(token:String,previous:String,points:[CGPoint]=[]) -> SuggestionItem? {
        guard preparation.wait(timeout:.now()) == .success else { return nil }
        // An immediate separator supersedes any queued partial-word work.
        revisionLock.lock()
        latest &+= 1
        let cached=readyItem
        readyItem=nil
        revisionLock.unlock()
        if let saved=cached, saved.0==token, saved.1==previous, saved.2==points { return saved.3 }
        let result = BoundaryResult()
        let deadline = DispatchTime.now() + .milliseconds(2)
        queue.async { [weak self] in
            defer { result.ready.signal() }
            guard DispatchTime.now() < deadline else { return }
            result.item = self?.suggestOnQueue(token:token,prevWord:previous,maxOut:1,points:points).first
        }
        // No late document edits. Timeout leaves the original spelling intact.
        guard result.ready.wait(timeout:deadline) == .success else { return nil }
        return result.item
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
        return nil
    }

    deinit {
        if let h = handle { gb_engine_destroy(h) }
    }

    func configure(_ profile:Profile) {
        invalidateRanking()
        queue.async(group:preparation) { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_clear_personal_words(h)
            gb_engine_set_flags(h,true,true,true)
            if profile.options.mixed != false {
                for word in MixedWords.words {gb_engine_add_personal_word(h,word,false)}
            }
            for (word,n) in profile.words where n >= 3 || profile.pins.contains(word) {
                gb_engine_add_personal_word(h,word,profile.pins.contains(word))
                for _ in 0..<min(4,max(1,n-2)) { gb_engine_record_acceptance(h,word) }
            }
            for (word,change) in profile.rejected { gb_engine_record_rejection(h,word,change) }
            gb_engine_set_flags(h,profile.correct,profile.swipe,profile.learn)
        }
    }

    public func setFlags(autocorrect: Bool, swipe: Bool, learning: Bool) {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_set_flags(h, autocorrect, swipe, learning)
        }
    }

    public func addPersonalWord(_ word: String, pinned: Bool = false) {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_add_personal_word(h, word, pinned)
        }
    }

    public func removePersonalWord(_ word: String) {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_remove_personal_word(h, word)
        }
    }

    public func clearPersonalWords() {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_clear_personal_words(h)
        }
    }

    public func recordRejection(typed: String, rejectedCorrection: String) {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_record_rejection(h, typed, rejectedCorrection)
        }
    }

    public func recordAcceptance(_ word: String) {
        invalidateRanking()
        queue.async { [weak self] in
            guard let self, let h = self.handle else { return }
            gb_engine_record_acceptance(h, word)
        }
    }

    public func isProtectedToken(_ token: String) -> Bool {
        gb_engine_is_protected_token(token)
    }

    public func suggestSync(token: String, prevWord: String = "", maxOut: Int = 3) -> [SuggestionItem] {
        queue.sync { suggestOnQueue(token:token, prevWord:prevWord, maxOut:maxOut) }
    }

    private func suggestOnQueue(token:String, prevWord:String, maxOut:Int, points:[CGPoint]=[]) -> [SuggestionItem] {
            guard let h = handle, !token.isEmpty || !prevWord.isEmpty else { return [] }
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

    #if DEBUG
    func holdWorkerForTest(_ gate:DispatchSemaphore) {
        queue.async { _ = gate.wait(timeout:.now() + .seconds(1)) }
    }
    #endif

    public func suggestAsync(token: String, prevWord: String = "", points:[CGPoint] = [], completion: @escaping ([SuggestionItem]) -> Void) {
        revisionLock.lock()
        latest &+= 1
        readyItem=nil
        let ticket = latest
        revisionLock.unlock()
        // Drop superseded tickets on the serial queue without delaying the final tap.
        queue.async { [weak self] in
            guard let self else { return }
            self.revisionLock.lock()
            let current = self.latest == ticket
            self.revisionLock.unlock()
            guard current else { return }
            let items = self.suggestOnQueue(token: token, prevWord: prevWord, maxOut: 3, points:points)
            self.revisionLock.lock()
            if self.latest==ticket, !token.isEmpty, let first=items.first {
                self.readyItem=(token,prevWord,points,first)
            }
            self.revisionLock.unlock()
            DispatchQueue.main.async { completion(items) }
        }
    }

    public func decodeSwipeSync(points: [CGPoint], durationMs: Double, prevWord: String = "", maxOut: Int = 3) -> [SuggestionItem] {
        queue.sync {
            guard let h = handle, !points.isEmpty else { return [] }
            let gbPts = points.map { GBPoint(x: Float($0.x), y: Float($0.y)) }
            var buffer = Array(repeating: GBCandidate(), count: maxOut)
            let count = gbPts.withUnsafeBufferPointer { ptr in
                gb_engine_decode_swipe(h, ptr.baseAddress, ptr.count, durationMs, prevWord, &buffer, maxOut)
            }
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
            points.withUnsafeBufferPointer { gb_engine_set_centers(h,$0.baseAddress,$0.count) }
        }
    }
}
