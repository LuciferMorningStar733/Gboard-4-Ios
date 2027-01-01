import XCTest
import Foundation
@testable import GlassBoard

private final class CheckpointSinkLog: @unchecked Sendable {
    private let lock=NSLock()
    private var values=[String]()
    func append(_ value:String){
        lock.lock();defer{lock.unlock()}
        values.append(value)
    }
    var snapshot:[String]{
        lock.lock();defer{lock.unlock()}
        return values
    }
}

final class FlightCheckpointMailboxTests:XCTestCase {
    func testSlowSinkRetainsOnlyEraseAndNewestPostClearCheckpoint() {
        let queue=DispatchQueue(label:"test.flight.mailbox.slow")
        let started=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        let log=CheckpointSinkLog()
        let writer=FlightCheckpointMailbox<Int>(queue:queue){ work in
            switch work {
            case .save(let n):
                if n==1{started.signal();_ = release.wait(timeout:.now()+5)}
                log.append("save:\(n)")
            case .erase:log.append("erase")
            }
        }
        writer.save(1)
        guard started.wait(timeout:.now()+3) == .success else{
            release.signal();XCTFail("Synthetic sink failed to start");return
        }
        defer{release.signal()}
        for n in 2...5000{writer.save(n)}
        XCTAssertTrue(writer.testPending.save)
        XCTAssertFalse(writer.testPending.erase)
        XCTAssertTrue(writer.testPending.running)
        writer.erase()
        XCTAssertTrue(writer.testPending.erase)
        XCTAssertFalse(writer.testPending.save)
        writer.save(5001);writer.save(5002)
        XCTAssertTrue(writer.testPending.erase)
        XCTAssertTrue(writer.testPending.save)
        release.signal();queue.sync{}
        XCTAssertEqual(log.snapshot,["save:1","erase","save:5002"])
        XCTAssertFalse(writer.testPending.running)
        XCTAssertFalse(writer.testPending.erase)
        XCTAssertFalse(writer.testPending.save)
    }

    func testRepeatedClearBeforeWorkerRunsDiscardsOldAndPostClearPendingData() {
        let queue=DispatchQueue(label:"test.flight.mailbox.initial-gate")
        let started=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        queue.async{started.signal();_ = release.wait(timeout:.now()+5)}
        guard started.wait(timeout:.now()+3) == .success else{
            release.signal();XCTFail("Synthetic queue failed to start");return
        }
        defer{release.signal()}
        let log=CheckpointSinkLog()
        let writer=FlightCheckpointMailbox<Int>(queue:queue){work in
            switch work {
            case .save(let n):log.append("save:\(n)")
            case .erase:log.append("erase")
            }
        }
        writer.save(1);writer.erase()
        writer.save(2);writer.erase();writer.erase()
        XCTAssertTrue(writer.testPending.erase)
        XCTAssertFalse(writer.testPending.save)
        release.signal();queue.sync{}
        XCTAssertEqual(log.snapshot,["erase"])
        // Restart after a fully drained/idle worker.
        writer.save(3);queue.sync{}
        XCTAssertEqual(log.snapshot,["erase","save:3"])
    }

    func testConcurrentProducersAndIdleRestartPreserveFinalClearBarrier() {
        let queue=DispatchQueue(label:"test.flight.mailbox.concurrent")
        let log=CheckpointSinkLog()
        let writer=FlightCheckpointMailbox<Int>(queue:queue){work in
            switch work {
            case .save(let n):log.append("save:\(n)")
            case .erase:log.append("erase")
            }
        }
        DispatchQueue.concurrentPerform(iterations:1000){n in writer.save(n)}
        writer.erase();writer.save(1001);queue.sync{}
        XCTAssertEqual(Array(log.snapshot.suffix(2)),["erase","save:1001"])
        XCTAssertFalse(writer.testPending.running)
        for n in 1002...1011{writer.save(n);queue.sync{}}
        XCTAssertEqual(Array(log.snapshot.suffix(10)),(1002...1011).map{"save:\($0)"})
    }

    @MainActor func testCoarseHourExpiryIncludes23ButRejects24FutureAndInvalid() throws {
        let checkpoint=FlightRecorderRuntime.Checkpoint(hour:100,closed:true,aggregate:FlightRecorderAggregate.Summary())
        for hour in 100...123 {XCTAssertTrue(checkpoint.isFresh(currentHour:hour))}
        XCTAssertFalse(checkpoint.isFresh(currentHour:99))
        XCTAssertFalse(checkpoint.isFresh(currentHour:124))
        XCTAssertFalse(checkpoint.isFresh(currentHour:Int.max))
        let invalid=FlightRecorderRuntime.Checkpoint(hour:-1,closed:false,aggregate:FlightRecorderAggregate.Summary())
        XCTAssertFalse(invalid.isFresh(currentHour:0))
        let last=FlightRecorderRuntime.Checkpoint(hour:Int.max,closed:true,aggregate:FlightRecorderAggregate.Summary())
        XCTAssertTrue(last.isFresh(currentHour:Int.max))
        let restored=try JSONDecoder().decode(FlightRecorderRuntime.Checkpoint.self,from:JSONEncoder().encode(checkpoint))
        XCTAssertTrue(restored.isFresh(currentHour:123))
        XCTAssertEqual(restored.hour,100)
        XCTAssertTrue(restored.closed)
    }
    @MainActor func testLatestTypedLifecycleMarkerKeepsOriginalCoarseHour() {
        let queue=DispatchQueue(label:"test.flight.mailbox.typed")
        let started=DispatchSemaphore(value:0),release=DispatchSemaphore(value:0)
        queue.async{started.signal();_ = release.wait(timeout:.now()+5)}
        guard started.wait(timeout:.now()+3) == .success else{
            release.signal();XCTFail("Synthetic typed queue failed to start");return
        }
        defer{release.signal()}
        let log=CheckpointSinkLog()
        let writer=FlightCheckpointMailbox<FlightRecorderRuntime.Checkpoint>(queue:queue){work in
            switch work {
            case .save(let checkpoint):log.append("hour:\(checkpoint.hour),closed:\(checkpoint.closed)")
            case .erase:log.append("erase")
            }
        }
        let aggregate=FlightRecorderAggregate.Summary()
        writer.save(.init(hour:100,closed:false,aggregate:aggregate))
        writer.erase()
        writer.save(.init(hour:101,closed:false,aggregate:aggregate))
        writer.save(.init(hour:102,closed:true,aggregate:aggregate))
        release.signal();queue.sync{}
        XCTAssertEqual(log.snapshot,["erase","hour:102,closed:true"])
    }

}
