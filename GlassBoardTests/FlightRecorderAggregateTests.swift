import XCTest
@testable import GlassBoard

final class FlightRecorderAggregateTests:XCTestCase {
    func testDefaultOnAndScopeGating() {
        var f=FlightRecorderAggregate()
        XCTAssertTrue(f.enabled)
        f.record(stage:.proxyInsert,ms:3,allowedScope:false,now:1)
        f.record(event:.contact,allowedScope:false,now:1)
        XCTAssertEqual(f.summary(now:1).timing[FlightRecorderAggregate.Stage.proxyInsert.rawValue].count,0)
        f.record(stage:.proxyInsert,ms:3,allowedScope:true,now:1)
        f.record(event:.contact,allowedScope:true,now:2)
        let s=f.summary(now:2)
        XCTAssertEqual(s.timing[FlightRecorderAggregate.Stage.proxyInsert.rawValue].count,1)
        XCTAssertEqual(s.events[FlightRecorderAggregate.Event.contact.rawValue],1)
        f.setEnabled(false)
        f.record(event:.contact,allowedScope:true,now:3)
        XCTAssertEqual(f.summary(now:3).events[FlightRecorderAggregate.Event.contact.rawValue],0)
    }
    func testBoundedWindowsClockAndPercentiles() {
        var f=FlightRecorderAggregate()
        for i in 0..<20 {f.record(stage:.orderedRelease,ms:12,allowedScope:true,now:Double(i)*300)}
        let s=f.summary(now:19*300)
        let h=s.timing[FlightRecorderAggregate.Stage.orderedRelease.rawValue]
        XCTAssertEqual(h.count,12);XCTAssertEqual(h.percentileUpper(0.95),12)
        f.record(stage:.orderedRelease,ms:.nan,allowedScope:true,now:19*300)
        XCTAssertEqual(f.summary(now:19*300).timing[FlightRecorderAggregate.Stage.orderedRelease.rawValue].count,12)
        XCTAssertEqual(f.summary(now:31*300).timing[FlightRecorderAggregate.Stage.orderedRelease.rawValue].count,0)
        f.record(stage:.echoAck,ms:100,allowedScope:true,now:32*300)
        XCTAssertEqual(f.summary(now:1).timing[FlightRecorderAggregate.Stage.echoAck.rawValue].count,0)
    }
    func testExportSchemaHasOnlyAggregateFields() throws {
        var f=FlightRecorderAggregate()
        f.record(event:.switchRequest,allowedScope:true,now:10)
        f.sampleMemory(rssMiB:22,footprintMiB:19,allowedScope:true,now:15)
        let s=f.summary(now:20),d=try JSONEncoder().encode(s)
        XCTAssertLessThan(d.count,8192)
        let keys=try XCTUnwrap(JSONSerialization.jsonObject(with:d) as? [String:Any])
        XCTAssertEqual(Set(keys.keys),["schema","timing","events","memorySamples","sampledRSSMaxMiB","sampledFootprintMaxMiB"])
        let back=try JSONDecoder().decode(FlightRecorderAggregate.Summary.self,from:d)
        XCTAssertTrue(back.valid);XCTAssertEqual(back,s)
        f.clear();XCTAssertEqual(f.summary(now:21).memorySamples,0)
    }
}
