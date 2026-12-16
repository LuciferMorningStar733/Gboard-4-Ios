import Foundation
import CoreGraphics

public struct SwipePoint: Equatable, Sendable {
    public let location: CGPoint
    public let timestamp: TimeInterval

    public init(location: CGPoint, timestamp: TimeInterval) {
        self.location = location
        self.timestamp = timestamp
    }
}

/// Real spatial-path swipe decoder.
/// Resamples the normalized gesture path and scores dictionary words by DTW distance
/// against each word's ideal QWERTY key-center polyline + word frequency + bigram context.
public final class SwipeDecoder {
    private let dictionary: DictionaryStore
    private let keyCenters: [Character: CGPoint]
    private let resampleCount = 24

    public init(dictionary: DictionaryStore) {
        self.dictionary = dictionary
        var map: [Character: CGPoint] = [:]
        for key in KeyboardLayoutSpec.lettersKeys where key.kind == .character {
            if let ch = key.output.lowercased().first, ch.isLetter {
                map[ch] = CGPoint(x: key.frame.centerX, y: key.frame.centerY)
            }
        }
        self.keyCenters = map
    }

    /// Decodes a normalized swipe path (coordinates in 0...1 x 0...1) into top-N candidate words.
    /// Rejects accidental short taps/jiggles (< 0.06 normalized travel or < 2 samples).
    public func decode(
        normalizedPath: [SwipePoint],
        previousWord: String? = nil,
        limit: Int = 3
    ) -> [CorrectionCandidate] {
        guard normalizedPath.count >= 3 else { return [] }
        let totalLength = pathLength(normalizedPath.map(\.location))
        guard totalLength >= 0.06 else { return [] }

        let resampled = resample(normalizedPath.map(\.location), count: resampleCount)
        guard let startPt = resampled.first, let endPt = resampled.last else { return [] }

        let startKeys = nearestCharacters(to: startPt, maxDist: 0.16)
        let endKeys = nearestCharacters(to: endPt, maxDist: 0.16)
        guard !startKeys.isEmpty, !endKeys.isEmpty else { return [] }

        var results: [CorrectionCandidate] = []
        for word in dictionary.allCandidateWords() {
            guard word.count >= 2,
                  let first = word.first, let last = word.last,
                  startKeys.contains(first), endKeys.contains(last) else {
                continue
            }
            guard let ideal = idealPolyline(for: word) else { continue }
            let dtw = dtwDistance(resampled, ideal)
            let avgPointDist = dtw / Double(resampleCount)
            if avgPointDist > 0.13 { continue }

            let freq = dictionary.frequency(of: word)
            let bigram = dictionary.bigramBoost(previousWord: previousWord, candidate: word)
            let score = (freq + bigram) - (avgPointDist * 38000.0)
            results.append(CorrectionCandidate(
                word: dictionary.preferredCasing(for: word),
                score: score,
                editCost: avgPointDist * 10.0,
                isAutoReplaceSafe: true
            ))
        }

        results.sort { $0.score > $1.score }
        return Array(results.prefix(limit))
    }

    private func nearestCharacters(to pt: CGPoint, maxDist: CGFloat) -> Set<Character> {
        var matches: Set<Character> = []
        for (ch, center) in keyCenters {
            if hypot(pt.x - center.x, pt.y - center.y) <= maxDist {
                matches.insert(ch)
            }
        }
        return matches
    }

    private func idealPolyline(for word: String) -> [CGPoint]? {
        var pts: [CGPoint] = []
        for ch in word {
            guard let c = keyCenters[ch] else { return nil }
            if pts.last != c {
                pts.append(c)
            }
        }
        if pts.count == 1, let only = pts.first {
            pts.append(only)
        }
        return resample(pts, count: resampleCount)
    }

    private func pathLength(_ pts: [CGPoint]) -> CGFloat {
        guard pts.count > 1 else { return 0 }
        var total: CGFloat = 0
        for i in 1..<pts.count {
            total += hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
        }
        return total
    }

    private func resample(_ pts: [CGPoint], count: Int) -> [CGPoint] {
        guard !pts.isEmpty else { return [] }
        if pts.count == 1 { return Array(repeating: pts[0], count: count) }
        let total = pathLength(pts)
        if total < 1e-6 { return Array(repeating: pts[0], count: count) }

        let step = total / CGFloat(count - 1)
        var out: [CGPoint] = [pts[0]]
        var accum: CGFloat = 0
        var prev = pts[0]
        var idx = 1
        while idx < pts.count {
            let curr = pts[idx]
            let d = hypot(curr.x - prev.x, curr.y - prev.y)
            if accum + d >= step {
                let t = (step - accum) / max(d, 1e-6)
                let nx = prev.x + t * (curr.x - prev.x)
                let ny = prev.y + t * (curr.y - prev.y)
                let np = CGPoint(x: nx, y: ny)
                out.append(np)
                prev = np
                accum = 0
            } else {
                accum += d
                prev = curr
                idx += 1
            }
        }
        while out.count < count {
            out.append(pts.last!)
        }
        return Array(out.prefix(count))
    }

    private func dtwDistance(_ a: [CGPoint], _ b: [CGPoint]) -> Double {
        let m = a.count
        let n = b.count
        var dp = Array(repeating: Array(repeating: Double.infinity, count: n + 1), count: m + 1)
        dp[0][0] = 0
        for i in 1...m {
            for j in 1...n {
                let cost = Double(hypot(a[i - 1].x - b[j - 1].x, a[i - 1].y - b[j - 1].y))
                dp[i][j] = cost + min(dp[i - 1][j], dp[i][j - 1], dp[i - 1][j - 1])
            }
        }
        return dp[m][n]
    }
}
