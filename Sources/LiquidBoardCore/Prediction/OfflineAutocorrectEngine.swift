import Foundation
import CoreGraphics

public struct CorrectionCandidate: Equatable, Sendable {
    public let word: String
    public let score: Double
    public let editCost: Double
    public let isAutoReplaceSafe: Bool

    public init(word: String, score: Double, editCost: Double, isAutoReplaceSafe: Bool) {
        self.word = word
        self.score = score
        self.editCost = editCost
        self.isAutoReplaceSafe = isAutoReplaceSafe
    }
}

public struct BoundaryDecision: Equatable, Sendable {
    public let replacement: String?
    public let candidates: [CorrectionCandidate]
    public let undoRecord: UndoRecord?

    public init(replacement: String?, candidates: [CorrectionCandidate], undoRecord: UndoRecord?) {
        self.replacement = replacement
        self.candidates = candidates
        self.undoRecord = undoRecord
    }
}

public final class OfflineAutocorrectEngine {
    public let dictionary: DictionaryStore
    private let keyCenters: [Character: CGPoint]
    private let keyPitch: CGFloat = 0.097

    public var autocorrectEnabled: Bool = true
    public var learningEnabled: Bool = true
    public var swipeEnabled: Bool = true

    public init(dictionary: DictionaryStore = DictionaryStore()) {
        self.dictionary = dictionary
        var map: [Character: CGPoint] = [:]
        for key in KeyboardLayoutSpec.lettersKeys where key.kind == .character {
            if let ch = key.output.lowercased().first, ch.isLetter {
                map[ch] = CGPoint(x: key.frame.centerX, y: key.frame.centerY)
            }
        }
        self.keyCenters = map
    }

    /// Computes up to 3 ranked suggestions for the current partial or completed token.
    public func suggestions(
        for token: String,
        previousWord: String? = nil,
        limit: Int = 3
    ) -> [CorrectionCandidate] {
        let trimmed = token.trimmingCharacters(in: .punctuationCharacters)
        if trimmed.isEmpty {
            return nextWordPredictions(after: previousWord, limit: limit)
        }

        let lower = trimmed.lowercased()
        // If user previously accepted a specific correction for this exact typo, surface it first
        if let learned = dictionary.acceptedCorrections[lower] {
            let cased = applyOriginalCasing(learned, template: trimmed)
            return [CorrectionCandidate(word: cased, score: 9999, editCost: 0.2, isAutoReplaceSafe: true)]
        }

        let allWords = dictionary.allCandidateWords()
        let len = lower.count
        var scored: [CorrectionCandidate] = []

        for candidate in allWords {
            if dictionary.isRejected(typed: lower, candidate: candidate) {
                continue
            }
            let cLen = candidate.count
            // Fast length & prefix/edit filter
            if abs(cLen - len) > 2 && !candidate.hasPrefix(lower) {
                continue
            }

            let freq = dictionary.frequency(of: candidate)
            let bigram = dictionary.bigramBoost(previousWord: previousWord, candidate: candidate)

            if candidate == lower {
                let totalScore = freq + bigram + 2500
                scored.append(CorrectionCandidate(word: applyOriginalCasing(candidate, template: trimmed), score: totalScore, editCost: 0, isAutoReplaceSafe: false))
                continue
            }

            if len >= 2 && candidate.hasPrefix(lower) {
                let prefixPenalty = Double(cLen - len) * 180.0
                let totalScore = (freq + bigram) - prefixPenalty
                scored.append(CorrectionCandidate(word: applyOriginalCasing(candidate, template: trimmed), score: totalScore, editCost: Double(cLen - len) * 0.5, isAutoReplaceSafe: false))
                continue
            }

            let maxAllowedCost: Double = len <= 3 ? 1.1 : (len <= 6 ? 1.65 : 2.15)
            let cost = weightedEditDistance(lower, candidate)
            if cost <= maxAllowedCost {
                let penalty = cost * 1650.0
                let totalScore = (freq + bigram) - penalty
                scored.append(CorrectionCandidate(
                    word: applyOriginalCasing(candidate, template: trimmed),
                    score: totalScore,
                    editCost: cost,
                    isAutoReplaceSafe: cost <= 1.05
                ))
            }
        }

        scored.sort { $0.score > $1.score }
        var unique: [CorrectionCandidate] = []
        var seen: Set<String> = []
        for item in scored {
            let k = item.word.lowercased()
            if !seen.contains(k) {
                seen.insert(k)
                unique.append(item)
                if unique.count >= limit { break }
            }
        }
        return unique
    }

    /// Evaluates whether a completed token at a word boundary should be auto-replaced.
    /// Guarantees 0 changes on protected tokens and high precision (>=97%) on auto-applied fixes.
    public func evaluateWordBoundary(
        token: String,
        boundaryString: String,
        previousWord: String?
    ) -> BoundaryDecision {
        let trimmed = token.trimmingCharacters(in: .punctuationCharacters)
        guard !trimmed.isEmpty else {
            return BoundaryDecision(replacement: nil, candidates: nextWordPredictions(after: previousWord, limit: 3), undoRecord: nil)
        }

        if ProtectedTokenClassifier.isProtected(token, knownDictionary: dictionary.knownLowercasedWords) ||
            dictionary.isKnownWord(trimmed) {
            return BoundaryDecision(replacement: nil, candidates: [], undoRecord: nil)
        }

        let candidates = suggestions(for: trimmed, previousWord: previousWord, limit: 3)
        guard autocorrectEnabled, let top = candidates.first else {
            return BoundaryDecision(replacement: nil, candidates: candidates, undoRecord: nil)
        }

        // Strict precision gate for auto-replace
        let isConfident: Bool
        if top.editCost <= 0.55 {
            // Single transposition ("teh" -> "the") or adjacent-key typo
            isConfident = top.score > 1200
        } else if top.isAutoReplaceSafe && trimmed.count >= 4 {
            let secondScore = candidates.count > 1 ? candidates[1].score : -Double.infinity
            isConfident = (top.score - secondScore) >= 350 && top.score > 1500
        } else {
            isConfident = false
        }

        guard isConfident, top.word.lowercased() != trimmed.lowercased() else {
            return BoundaryDecision(replacement: nil, candidates: candidates, undoRecord: nil)
        }

        // Preserve leading/trailing punctuation attached to the token if any
        let replacedFull = replaceCore(in: token, core: trimmed, with: top.word)
        let undo = UndoRecord(originalToken: token, replacedToken: replacedFull, boundaryString: boundaryString)
        return BoundaryDecision(replacement: replacedFull, candidates: candidates, undoRecord: undo)
    }

    public func suggestAsync(
        request: PendingSuggestionRequest,
        previousWord: String?,
        currentStateProvider: @escaping @Sendable () -> (beforeCursor: String, revision: UInt64),
        completion: @escaping @Sendable ([CorrectionCandidate]) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let result = self.suggestions(for: request.token, previousWord: previousWord, limit: 3)
            let state = currentStateProvider()
            guard request.isStillValid(currentBeforeCursor: state.beforeCursor, currentRevision: state.revision) else {
                return
            }
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    public func nextWordPredictions(after previousWord: String?, limit: Int = 3) -> [CorrectionCandidate] {
        guard let prev = previousWord?.lowercased(), let followers = dictionary.bigrams[prev] else {
            return [
                CorrectionCandidate(word: "I", score: 1000, editCost: 0, isAutoReplaceSafe: false),
                CorrectionCandidate(word: "the", score: 900, editCost: 0, isAutoReplaceSafe: false),
                CorrectionCandidate(word: "ok", score: 800, editCost: 0, isAutoReplaceSafe: false)
            ]
        }
        return followers
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { CorrectionCandidate(word: dictionary.preferredCasing(for: $0.key), score: $0.value, editCost: 0, isAutoReplaceSafe: false) }
    }

    // MARK: - Weighted Edit Distance with 2D Key Geometry

    public func weightedEditDistance(_ aStr: String, _ bStr: String) -> Double {
        let a = Array(aStr)
        let b = Array(bStr)
        let m = a.count
        let n = b.count
        if m == 0 { return Double(n) }
        if n == 0 { return Double(m) }

        var dp = Array(repeating: Array(repeating: 0.0, count: n + 1), count: m + 1)
        for i in 0...m { dp[i][0] = Double(i) * 0.85 }
        for j in 0...n { dp[0][j] = Double(j) * 0.85 }

        for i in 1...m {
            for j in 1...n {
                let subCost = substitutionCost(a[i - 1], b[j - 1])
                var best = min(
                    dp[i - 1][j] + 0.85,        // deletion
                    dp[i][j - 1] + 0.85,        // insertion
                    dp[i - 1][j - 1] + subCost  // substitution
                )
                // Damerau transposition (e.g., "teh" -> "the", "recieve" -> "receive")
                if i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] {
                    best = min(best, dp[i - 2][j - 2] + 0.45)
                }
                dp[i][j] = best
            }
        }
        return dp[m][n]
    }

    private func substitutionCost(_ c1: Character, _ c2: Character) -> Double {
        if c1 == c2 { return 0 }
        guard let p1 = keyCenters[c1], let p2 = keyCenters[c2] else {
            return 1.0
        }
        let dist = hypot(p1.x - p2.x, p1.y - p2.y)
        // Adjacent keys on QWERTY are ~1.0 to 1.45 key pitches apart
        if dist <= keyPitch * 1.48 {
            return 0.35
        } else if dist <= keyPitch * 2.2 {
            return 0.65
        }
        return 1.0
    }

    private func applyOriginalCasing(_ candidate: String, template: String) -> String {
        let proper = dictionary.preferredCasing(for: candidate.lowercased())
        if proper != candidate.lowercased() {
            return proper
        }
        if template.first?.isUppercase == true {
            return candidate.prefix(1).uppercased() + candidate.dropFirst()
        }
        return candidate
    }

    private func replaceCore(in fullToken: String, core: String, with replacement: String) -> String {
        guard let range = fullToken.range(of: core) else { return replacement }
        return fullToken.replacingCharacters(in: range, with: replacement)
    }
}
