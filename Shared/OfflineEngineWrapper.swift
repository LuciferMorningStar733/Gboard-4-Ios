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
/// Automatically loads bundled `lexicon_en_in.tsv` and hydrates on-device adaptive learning.
public final class OfflineEngineWrapper {
    private var handle: OpaquePointer?
    private let queue = DispatchQueue(label: "com.local.glassboard.engine", qos: .userInteractive)
    public let learningStore: AdaptiveLearningStore

    public init(lexiconPath: String? = nil, learningStore: AdaptiveLearningStore = .shared) {
        self.learningStore = learningStore
        let resolvedPath = lexiconPath ?? Self.defaultBundledLexiconPath()
        if let path = resolvedPath {
            self.handle = gb_engine_create(path)
        } else {
            self.handle = gb_engine_create(nil)
        }
        hydrateFromLearningStore()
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

    public func hydrateFromLearningStore() {
        queue.sync {
            guard let h = handle else { return }
            gb_engine_set_flags(
                h,
                learningStore.autocorrectEnabled,
                learningStore.swipeEnabled,
                learningStore.learningEnabled
            )
            for item in learningStore.loadPersonalWords() {
                gb_engine_add_personal_word(h, item.word, item.isPinned)
            }
            for rej in learningStore.loadRejections() {
                gb_engine_record_rejection(h, rej.typed, rej.rejected)
            }
            for (bi, count) in learningStore.loadBigrams() {
                for _ in 0..<min(count, 5) {
                    gb_engine_record_bigram(h, bi.prev, bi.word)
                }
            }
        }
    }

    public func setFlags(autocorrect: Bool, swipe: Bool, learning: Bool) {
        learningStore.autocorrectEnabled = autocorrect
        learningStore.swipeEnabled = swipe
        learningStore.learningEnabled = learning
        queue.async { [weak self] in
            guard let h = self?.handle else { return }
            gb_engine_set_flags(h, autocorrect, swipe, learning)
        }
    }

    public func addPersonalWord(_ word: String, pinned: Bool = false) {
        learningStore.saveOrUpdateWord(word, pinned: pinned)
        queue.sync {
            guard let h = handle else { return }
            gb_engine_add_personal_word(h, word, pinned)
        }
    }

    public func removePersonalWord(_ word: String) {
        learningStore.deleteWord(word)
        queue.sync {
            guard let h = handle else { return }
            gb_engine_remove_personal_word(h, word)
        }
    }

    public func clearPersonalWords() {
        learningStore.clearAll()
        queue.sync {
            guard let h = handle else { return }
            gb_engine_clear_personal_words(h)
        }
    }

    public func recordRejection(typed: String, rejectedCorrection: String) {
        learningStore.recordRejection(typed: typed, rejected: rejectedCorrection)
        queue.async { [weak self] in
            guard let h = self?.handle else { return }
            gb_engine_record_rejection(h, typed, rejectedCorrection)
        }
    }

    public func recordAcceptance(_ word: String, prevWord: String = "") {
        if learningStore.learningEnabled {
            learningStore.saveOrUpdateWord(word, pinned: nil)
            if !prevWord.isEmpty {
                learningStore.recordBigram(prev: prevWord, word: word)
            }
        }
        queue.async { [weak self] in
            guard let h = self?.handle else { return }
            gb_engine_record_acceptance(h, word)
            if !prevWord.isEmpty {
                gb_engine_record_bigram(h, prevWord, word)
            }
        }
    }

    public func observeBoundaryWord(_ word: String, prevWord: String = "") {
        guard learningStore.learningEnabled, !word.isEmpty else { return }
        if !isProtectedToken(word) {
            let promoted = learningStore.observeTypedWord(word)
            if promoted {
                queue.async { [weak self] in
                    guard let h = self?.handle else { return }
                    gb_engine_add_personal_word(h, word, false)
                }
            }
        }
        if !prevWord.isEmpty {
            learningStore.recordBigram(prev: prevWord, word: word)
            queue.async { [weak self] in
                guard let h = self?.handle else { return }
                gb_engine_record_bigram(h, prevWord, word)
            }
        }
    }

    public func isProtectedToken(_ token: String) -> Bool {
        gb_engine_is_protected_token(token)
    }

    public func suggestSync(token: String, prevWord: String = "", maxOut: Int = 3) -> [SuggestionItem] {
        queue.sync {
            guard let h = handle, !token.isEmpty else { return [] }
            var buffer = Array(repeating: GBCandidate(), count: maxOut)
            let count = gb_engine_suggest(h, token, prevWord, &buffer, maxOut)
            return (0..<count).map { idx in
                var c = buffer[idx]
                let word = withUnsafePointer(to: &c.word) { ptr in
                    ptr.withMemoryRebound(to: CChar.self, capacity: 64) { String(cString: $0) }
                }
                return SuggestionItem(word: word, score: c.score, autoApply: c.auto_apply)
            }
        }
    }

    public func suggestAsync(token: String, prevWord: String = "", completion: @escaping ([SuggestionItem]) -> Void) {
        queue.async { [weak self] in
            guard let self else { return }
            let items = self.suggestSync(token: token, prevWord: prevWord, maxOut: 3)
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
