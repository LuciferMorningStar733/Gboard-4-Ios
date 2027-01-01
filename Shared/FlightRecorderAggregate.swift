import Foundation

/// Non-text, fixed-schema rolling diagnostics. No API accepts strings,
/// key IDs, touch coordinates, host identifiers, cursor content, or raw traces.
/// The caller must pass a freshly verified allowed-language/visible scope.
/// Detailed practice traces belong only to the companion test screen.
struct FlightRecorderAggregate {
    enum Stage:Int,CaseIterable,Codable,Sendable {
        case downHandling, contactDuration, orderedRelease, beforeInsert, proxyInsert, echoAck, swipeBarrier, decode
    }
    enum Event:Int,CaseIterable,Codable,Sendable {
        case contact, delivered, rejectedOrCancelled, echoMatch, echoMismatch, swipeResult, swipeNoResult
        case denseRoute, fastRoute, neuralForward, switchRequest, appeared, disappeared, memoryWarning, pressureFallback
    }
    struct Histogram:Codable,Equatable,Sendable {
        static let upperMs:[Double]=[1,2,4,8,12,16.67,25,50,100,200,500,1000,5000,60000]
        private(set) var bins=[Int](repeating:0,count:Histogram.upperMs.count)
        var valid:Bool {
            bins.count==Self.upperMs.count && bins.allSatisfy{(0...1_000_000).contains($0)}
        }
        var count:Int { bins.reduce(0,+) }
        mutating func add(_ ms:Double) {
            guard ms.isFinite,(0...60000).contains(ms),valid,
                  let i=Self.upperMs.firstIndex(where:{$0>=ms}) else{return}
            bins[i]=min(1_000_000,bins[i]+1)
        }
        mutating func merge(_ other:Histogram) {
            guard valid,other.valid else{return}
            for i in bins.indices{bins[i]=min(1_000_000,bins[i]+other.bins[i])}
        }
        func percentileUpper(_ p:Double)->Double? {
            guard valid,count>0,p.isFinite,(0...1).contains(p) else{return nil}
            let target=max(1,Int(ceil(Double(count)*p)))
            var n=0
            for i in bins.indices{n+=bins[i];if n>=target{return Self.upperMs[i]}}
            return nil
        }
    }
    struct Summary:Codable,Equatable,Sendable {
        let schema:Int
        private(set) var timing:[Histogram]
        private(set) var events:[Int]
        private(set) var memorySamples=0
        private(set) var sampledRSSMaxMiB=0
        private(set) var sampledFootprintMaxMiB=0
        init(){
            schema=1
            timing=Stage.allCases.map{_ in Histogram()}
            events=Event.allCases.map{_ in 0}
        }
        var valid:Bool {
            schema==1 && timing.count==Stage.allCases.count && timing.allSatisfy{$0.valid} &&
                events.count==Event.allCases.count && events.allSatisfy{(0...1_000_000).contains($0)} &&
                (0...1_000_000).contains(memorySamples) && (0...4096).contains(sampledRSSMaxMiB) &&
                (0...4096).contains(sampledFootprintMaxMiB)
        }
        mutating func add(_ stage:Stage,_ ms:Double){timing[stage.rawValue].add(ms)}
        mutating func event(_ e:Event){events[e.rawValue]=min(1_000_000,events[e.rawValue]+1)}
        mutating func sampleMemory(rssMiB:Int,footprintMiB:Int){
            guard (0...4096).contains(rssMiB),(0...4096).contains(footprintMiB) else{return}
            memorySamples=min(1_000_000,memorySamples+1)
            sampledRSSMaxMiB=max(sampledRSSMaxMiB,rssMiB)
            sampledFootprintMaxMiB=max(sampledFootprintMaxMiB,footprintMiB)
        }
        mutating func merge(_ other:Summary){
            guard valid,other.valid else{return}
            for i in timing.indices{timing[i].merge(other.timing[i])}
            for i in events.indices{events[i]=min(1_000_000,events[i]+other.events[i])}
            memorySamples=min(1_000_000,memorySamples+other.memorySamples)
            sampledRSSMaxMiB=max(sampledRSSMaxMiB,other.sampledRSSMaxMiB)
            sampledFootprintMaxMiB=max(sampledFootprintMaxMiB,other.sampledFootprintMaxMiB)
        }
    }
    // Explicit finite ring: at most twelve five-minute windows, internal
    // monotonic window ID only; the user-exportable summary has no timestamps.
    private struct Window {
        let epoch:Int
        var summary:Summary
    }
    private var windows=[Window]()
    private(set) var enabled=true
    private static let duration=300.0
    private static let maxWindows=12
    mutating func setEnabled(_ value:Bool) {
        enabled=value
        if !value{windows.removeAll(keepingCapacity:false)}
    }
    mutating func clear(){windows.removeAll(keepingCapacity:false)}
    private mutating func advance(now:Double)->Bool {
        guard enabled,now.isFinite,(0...1.0e12).contains(now) else{return false}
        let epoch=Int(now/Self.duration)
        if let last=windows.last,epoch<last.epoch{clear()}
        windows.removeAll{epoch-$0.epoch>=Self.maxWindows}
        if windows.last?.epoch != epoch{
            windows.append(Window(epoch:epoch,summary:Summary()))
            if windows.count>Self.maxWindows{windows.removeFirst(windows.count-Self.maxWindows)}
        }
        return true
    }
    mutating func record(stage:Stage,ms:Double,allowedScope:Bool,now:Double){
        guard allowedScope,ms.isFinite,(0...60000).contains(ms),advance(now:now) else{return}
        windows[windows.count-1].summary.add(stage,ms)
    }
    mutating func record(event:Event,allowedScope:Bool,now:Double){
        guard allowedScope,advance(now:now) else{return}
        windows[windows.count-1].summary.event(event)
    }
    mutating func sampleMemory(rssMiB:Int,footprintMiB:Int,allowedScope:Bool,now:Double){
        guard allowedScope,(0...4096).contains(rssMiB),(0...4096).contains(footprintMiB),advance(now:now) else{return}
        windows[windows.count-1].summary.sampleMemory(rssMiB:rssMiB,footprintMiB:footprintMiB)
    }
    mutating func summary(now:Double)->Summary {
        guard advance(now:now) else{return Summary()}
        var result=Summary()
        for w in windows {result.merge(w.summary)}
        return result
    }
    // No timer, background task, writes, network or automatic export.
    // Caller may encode the typed summary only in the user's explicit report flow.
}
