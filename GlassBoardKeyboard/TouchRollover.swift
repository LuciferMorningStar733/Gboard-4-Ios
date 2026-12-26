import Foundation

/// Reconcile a provisional one-finger glide with a second finger landing.
/// During rapid typing, a loop or shallow roll can pass the motion gate before
/// overlap is visible. Both fingers must remain literal taps in that case.
struct TouchRollover<ID:Hashable> {
    static var rapidWindow:TimeInterval { 0.30 }
    private(set) var establishedGlide:ID?
    private var overlapping=Set<ID>()

    func contains(_ id:ID)->Bool { overlapping.contains(id) }

    mutating func establish(_ id:ID) {
        guard !overlapping.contains(id) else { return }
        establishedGlide=id
    }

    // Returns true if a provisionally detected glide was suppressed. A
    // genuinely established, longer single-finger swipe may finish even if
    // another thumb starts typing near its end.
    @discardableResult
    mutating func beginOverlap<S:Sequence>(_ active:S, establishedStart:TimeInterval?, at timestamp:TimeInterval)->Bool where S.Element==ID {
        overlapping.formUnion(active)
        guard let glide=establishedGlide else { return false }
        if let start=establishedStart {
            let elapsed=timestamp-start
            if elapsed.isFinite && elapsed >= Self.rapidWindow {
                overlapping.remove(glide)
                return false
            }
        }
        // Revoke permanently for this touch; a later move or a third finger
        // must not turn the same rapid rollover back into a swipe.
        establishedGlide=nil
        return true
    }

    @discardableResult
    mutating func finish(_ id:ID)->Bool {
        if establishedGlide==id { establishedGlide=nil }
        return overlapping.remove(id) != nil
    }

    mutating func clear() {
        establishedGlide=nil
        overlapping.removeAll()
    }
}
