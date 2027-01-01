import Foundation

/// Serial local checkpoint sink with a bounded latest-value mailbox.
/// Only the recorder's typed aggregate Checkpoint is used in production.
/// At most one operation is being consumed, one erase barrier is pending,
/// and one newer aggregate is pending. No disk work occurs under the lock.
final class FlightCheckpointMailbox<Payload:Sendable>: @unchecked Sendable {
    enum Work:Sendable {
        case save(Payload)
        case erase
    }

    private let queue:DispatchQueue
    private let consume:@Sendable (Work)->Void
    private let lock=NSLock()
    // Every mutable field below is protected by lock.
    private var running=false
    private var pendingErase=false
    private var pendingSave:Payload?

    init(queue:DispatchQueue,consume:@escaping @Sendable (Work)->Void) {
        self.queue=queue
        self.consume=consume
    }

    func save(_ value:Payload){submit(.save(value))}
    func erase(){submit(.erase)}

    private func submit(_ work:Work) {
        lock.lock()
        switch work {
        case .save(let value):
            // A new checkpoint supersedes an older pending checkpoint.
            // Retain a pending erase: it must precede any post-clear save.
            pendingSave=value
        case .erase:
            // Delete discards all earlier unconsumed snapshots.
            pendingSave=nil
            pendingErase=true
        }
        let start = !running
        if start{running=true}
        lock.unlock()
        // A single worker is scheduled even if many producers arrive before it.
        if start{queue.async { [self] in drain() }}
    }

    private func take()->Work? {
        lock.lock()
        defer{lock.unlock()}
        if pendingErase{
            pendingErase=false
            return .erase
        }
        if let value=pendingSave {
            pendingSave=nil
            return .save(value)
        }
        // Atomically transition to idle; a concurrent submit schedules a
        // new worker. No producer is left waiting for an abandoned drain.
        running=false
        return nil
    }

    private func drain() {
        while let work=take(){consume(work)}
    }

    #if DEBUG
    // Test-only queue shape, no payload or production diagnostic storage.
    var testPending:(erase:Bool,save:Bool,running:Bool) {
        lock.lock()
        defer{lock.unlock()}
        return (pendingErase,pendingSave != nil,running)
    }
    #endif
}
