import Foundation

public struct BenchmarkCase: Sendable {
    public let typed: String
    public let previousWord: String?
    public let expected: String
    public let isProtectedClean: Bool

    public init(typed: String, previousWord: String? = nil, expected: String, isProtectedClean: Bool = false) {
        self.typed = typed
        self.previousWord = previousWord
        self.expected = expected
        self.isProtectedClean = isProtectedClean
    }
}

public struct BenchmarkReport: Sendable {
    public let totalTypoCases: Int
    public let top1Hits: Int
    public let top3Hits: Int
    public let autoAppliedCount: Int
    public let autoAppliedCorrect: Int
    public let totalProtectedCases: Int
    public let protectedFalseCorrections: Int
    public let averageSuggestLatencyMs: Double
    public let baselineTop1Hits: Int

    public var top1Rate: Double { totalTypoCases > 0 ? Double(top1Hits) / Double(totalTypoCases) : 0 }
    public var top3Recall: Double { totalTypoCases > 0 ? Double(top3Hits) / Double(totalTypoCases) : 0 }
    public var autoPrecision: Double { autoAppliedCount > 0 ? Double(autoAppliedCorrect) / Double(autoAppliedCount) : 1.0 }
    public var autoCoverage: Double { totalTypoCases > 0 ? Double(autoAppliedCount) / Double(totalTypoCases) : 0 }
    public var baselineTop1Rate: Double { totalTypoCases > 0 ? Double(baselineTop1Hits) / Double(totalTypoCases) : 0 }
}

public enum BenchmarkSuite {
    public static let heldOutCases: [BenchmarkCase] = [
        // Classic & two-thumb typos
        BenchmarkCase(typed: "teh", previousWord: "on", expected: "the"),
        BenchmarkCase(typed: "recieve", expected: "receive"),
        BenchmarkCase(typed: "seperate", expected: "separate"),
        BenchmarkCase(typed: "definately", expected: "definitely"),
        BenchmarkCase(typed: "tomorow", expected: "tomorrow"),
        BenchmarkCase(typed: "mesage", expected: "message"),
        BenchmarkCase(typed: "numbre", expected: "number"),
        BenchmarkCase(typed: "plese", expected: "please"),
        BenchmarkCase(typed: "thnaks", expected: "thanks"),
        BenchmarkCase(typed: "goign", expected: "going"),
        BenchmarkCase(typed: "waitting", expected: "waiting"),
        BenchmarkCase(typed: "probelm", expected: "problem"),
        BenchmarkCase(typed: "workign", expected: "working"),
        BenchmarkCase(typed: "becuase", expected: "because"),
        BenchmarkCase(typed: "wich", expected: "which"),
        BenchmarkCase(typed: "thier", expected: "their"),
        BenchmarkCase(typed: "freind", expected: "friend"),
        BenchmarkCase(typed: "mornign", previousWord: "good", expected: "morning"),
        BenchmarkCase(typed: "evning", previousWord: "good", expected: "evening"),
        BenchmarkCase(typed: "keybord", expected: "keyboard"),
        BenchmarkCase(typed: "wprk", previousWord: "to", expected: "work"),
        BenchmarkCase(typed: "hime", previousWord: "at", expected: "home"),
        BenchmarkCase(typed:typed: "goid", expected: "good"),
        BenchmarkCase(typed: "nive", expected: "nice"),
        BenchmarkCase(typed: "tine", previousWord: "on", expected: "time"),
        BenchmarkCase(typed: "calk", expected: "call"),
        BenchmarkCase(typed: "biyrani", expected: "biryani"),
        BenchmarkCase(typed: "hyderbad", previousWord: "in", expected: "Hyderabad"),

        // Protected clean tokens (must remain untouched)
        BenchmarkCase(typed: "Ameerpet", previousWord: "in", expected: "Ameerpet", isProtectedClean: true),
        BenchmarkCase(typed: "Sanathnagar", previousWord: "at", expected: "Sanathnagar", isProtectedClean: true),
        BenchmarkCase(typed: "haan", expected: "haan", isProtectedClean: true),
        BenchmarkCase(typed: "yaar", previousWord: "haan", expected: "yaar", isProtectedClean: true),
        BenchmarkCase(typed: "colour", expected: "colour", isProtectedClean: true),
        BenchmarkCase(typed: "organise", expected: "organise", isProtectedClean: true),
        BenchmarkCase(typed: "https://example.com/test", expected: "https://example.com/test", isProtectedClean: true),
        BenchmarkCase(typed: "user@example.in", expected: "user@example.in", isProtectedClean: true),
        BenchmarkCase(typed: "482910", expected: "482910", isProtectedClean: true),
        BenchmarkCase(typed: "camelCaseVar", expected: "camelCaseVar", isProtectedClean: true),
        BenchmarkCase(typed: "snake_case_id", expected: "snake_case_id", isProtectedClean: true),
        BenchmarkCase(typed: "loooool", expected: "loooool", isProtectedClean: true),
        BenchmarkCase(typed: "OTP", expected: "OTP", isProtectedClean: true)
    ]

    public static func run(engine: OfflineAutocorrectEngine) -> BenchmarkReport {
        let typos = heldOutCases.filter { !$0.isProtectedClean }
        let protectedCases = heldOutCases.filter { $0.isProtectedClean }

        var top1 = 0
        var top3 = 0
        var autoApplied = 0
        var autoCorrect = 0
        var baselineTop1 = 0
        var totalNs: UInt64 = 0

        for item in typos {
            let t0 = DispatchTime.now().uptimeNanoseconds
            let cands = engine.suggestions(for: item.typed, previousWord: item.previousWord, limit: 3)
            let decision = engine.evaluateWordBoundary(token: item.typed, boundaryString: " ", previousWord: item.previousWord)
            let t1 = DispatchTime.now().uptimeNanoseconds
            totalNs += (t1 - t0)

            if cands.first?.word.lowercased() == item.expected.lowercased() {
                top1 += 1
            }
            if cands.contains(where: { $0.word.lowercased() == item.expected.lowercased() }) {
                top3 += 1
            }
            if let rep = decision.replacement {
                autoApplied += 1
                if rep.lowercased() == item.expected.lowercased() {
                    autoCorrect += 1
                }
            }

            // Simple unweighted Levenshtein baseline (frequency-blind)
            if simpleBaselineTop1(for: item.typed, dictionary: engine.dictionary) == item.expected.lowercased() {
                baselineTop1 += 1
            }
        }

        var falseCorrections = 0
        for item in protectedCases {
            let decision = engine.evaluateWordBoundary(token: item.typed, boundaryString: " ", previousWord: item.previousWord)
            if decision.replacement != nil {
                falseCorrections += 1
            }
        }

        let avgMs = typos.isEmpty ? 0 : (Double(totalNs) / Double(typos.count)) / 1_000_000.0
        return BenchmarkReport(
            totalTypoCases: typos.count,
            top1Hits: top1,
            top3Hits: top3,
            autoAppliedCount: autoApplied,
            autoAppliedCorrect: autoCorrect,
            totalProtectedCases: protectedCases.count,
            protectedFalseCorrections: falseCorrections,
            averageSuggestLatencyMs: avgMs,
            baselineTop1Hits: baselineTop1
        )
    }

    private static func simpleBaselineTop1(for typed: String, dictionary: DictionaryStore) -> String? {
        let lower = typed.lowercased()
        var bestWord: String?
        var bestDist = Int.max
        for w in dictionary.knownLowercasedWords {
            if abs(w.count - lower.count) > 2 { continue }
            let d = unweightedLevenshtein(lower, w)
            if d < bestDist {
                bestDist = d
                bestWord = w
            }
        }
        return bestWord
    }

    private static func unweightedLevenshtein(_ aStr: String, _ bStr: String) -> Int {
        let a = Array(aStr)
        let b = Array(bStr)
        var dp = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { dp[i][0] = i }
        for j in 0...b.count { dp[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                dp[i][j] = min(dp[i - 1][j] + 1, dp[i][j - 1] + 1, dp[i - 1][j - 1] + cost)
            }
        }
        return dp[a.count][b.count]
    }
}
