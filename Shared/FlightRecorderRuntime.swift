import Foundation
import SwiftUI
import UIKit
import QuartzCore

/// Process-local diagnostics. No text or raw contact capture in this service.
/// Only typed aggregates can cross the explicit export boundary.
@MainActor final class FlightRecorderRuntime {
    static let shared=FlightRecorderRuntime()
    private static let enabledKey="synapse.flight.aggregate.enabled"
    private static let checkpointKey="synapse.flight.aggregate.checkpoint.v1"
    struct Checkpoint:Codable,Sendable {
        let hour:Int   // expiry metadata only; never copied into the report
        let closed:Bool
        let aggregate:FlightRecorderAggregate.Summary

        // Only coarse hours are retained. Reject the 24-hour bucket (rather
        // than accepting it) so a checkpoint can expire slightly early,
        // never up to an extra hour late. Reject future/invalid metadata.
        func isFresh(currentHour:Int)->Bool {
            guard hour>=0,currentHour>=hour,currentHour-hour<24 else{return false}
            return aggregate.valid
        }
    }
    private static let writer=FlightCheckpointMailbox<Checkpoint>(
        queue:DispatchQueue(label:"synapse.flight.aggregate.io",qos:.utility)
    ) { work in
        switch work {
        case .save(let report):
            if let bytes=try? JSONEncoder().encode(report),bytes.count<=8192 {
                UserDefaults.standard.set(bytes,forKey:"synapse.flight.aggregate.checkpoint.v1")
            }
        case .erase:
            UserDefaults.standard.removeObject(forKey:"synapse.flight.aggregate.checkpoint.v1")
        }
    }
    private var model=FlightRecorderAggregate()
    private var active=false
    private var lastEnqueue:Double = -1000
    private var loadedPrevious:Checkpoint?
    var enabled:Bool {model.enabled}
    var previous:Checkpoint? {
        guard enabled,let prior=loadedPrevious else{return nil}
        let hour=Int(Date().timeIntervalSince1970/3600)
        guard prior.isFresh(currentHour:hour) else{
            // Do not erase disk here: a newer current checkpoint may
            // already have replaced the expired previous-session value.
            loadedPrevious=nil
            return nil
        }
        return prior
    }

    init() {
        if let value=UserDefaults.standard.object(forKey:Self.enabledKey) as? Bool {model.setEnabled(value)}
        let hour=Int(Date().timeIntervalSince1970/3600)
        if let stored=UserDefaults.standard.object(forKey:Self.checkpointKey) {
            if enabled,let data=stored as? Data,data.count<=8192,
               let report=try? JSONDecoder().decode(Checkpoint.self,from:data),
               report.isFresh(currentHour:hour) {
                loadedPrevious=report
            } else {
                // Discard expired, invalid or disabled previous data.
                // A later valid save remains ordered after this erase.
                Self.writer.erase()
            }
        }
    }
    func setEnabled(_ value:Bool) {
        model.setEnabled(value)
        UserDefaults.standard.set(value,forKey:Self.enabledKey)
        if !value {active=false;clear()}
    }
    func clear() {
        model.clear();loadedPrevious=nil;lastEnqueue = -1000
        // Discard pending old snapshots; an in-flight old write may finish,
        // but the erase barrier runs before any post-clear checkpoint.
        // No saved text or personal profile is involved.
        Self.writer.erase()
    }
    func begin(allowed:Bool) {
        guard enabled,allowed,!active else{return}
        active=true
        model.record(event:.appeared,allowedScope:true,now:CACurrentMediaTime())
        checkpoint(force:true,closed:false)
    }
    func close() {
        guard enabled,active else{active=false;return}
        model.record(event:.disappeared,allowedScope:true,now:CACurrentMediaTime())
        checkpoint(force:true,closed:true)
        active=false
    }
    func record(stage:FlightRecorderAggregate.Stage,ms:Double,allowed:Bool) {
        guard enabled,allowed else{return}
        if !active{begin(allowed:true)}
        model.record(stage:stage,ms:ms,allowedScope:true,now:CACurrentMediaTime())
        checkpoint(force:false,closed:false)
    }
    func event(_ kind:FlightRecorderAggregate.Event,allowed:Bool) {
        guard enabled,allowed else{return}
        if !active{begin(allowed:true)}
        model.record(event:kind,allowedScope:true,now:CACurrentMediaTime())
        checkpoint(force:false,closed:false)
    }
    func memory(rss:UInt64,footprint:UInt64,allowed:Bool) {
        guard enabled,allowed,active else{return}
        model.sampleMemory(rssMiB:Int(clamping:rss/1_048_576),footprintMiB:Int(clamping:footprint/1_048_576),allowedScope:true,now:CACurrentMediaTime())
        checkpoint(force:false,closed:false)
    }
    private func checkpoint(force:Bool,closed:Bool) {
        let now=CACurrentMediaTime()
        guard enabled,force || now-lastEnqueue>=5 else{return}
        lastEnqueue=now
        // Capture actual coarse checkpoint hour and lifecycle marker now,
        // not when a potentially delayed worker finally performs the write.
        // Lifecycle begin/close remain immediate enqueue requests; the
        // mailbox bounds pending work, not the rate of forced requests.
        let report=Checkpoint(hour:Int(Date().timeIntervalSince1970/3600),closed:closed,aggregate:model.summary(now:now))
        guard report.aggregate.valid else{return}
        Self.writer.save(report)
    }
    func snapshot()->FlightRecorderAggregate.Summary {model.summary(now:CACurrentMediaTime())}
    struct Export:Codable {
        let schema:Int
        let current:FlightRecorderAggregate.Summary
        let previous:FlightRecorderAggregate.Summary?
        let previousCleanCloseRecorded:Bool?
    }
    func export()->String? {
        guard enabled else{return nil}
        let prior=previous
        let report=Export(schema:1,current:snapshot(),previous:prior?.aggregate,previousCleanCloseRecorded:prior?.closed)
        guard let d=try? JSONEncoder().encode(report),d.count<=8192 else{return nil}
        return String(data:d,encoding:.utf8)
    }
}

@MainActor struct FlightRecorderReportView:View {
    let canCopy:Bool
    @State private var snapshot=FlightRecorderAggregate.Summary()
    @State private var enabled=true
    @State private var status=""
    private func refresh(){
        let recorder=FlightRecorderRuntime.shared
        snapshot=recorder.snapshot();enabled=recorder.enabled
    }
    var body:some View {
        VStack(alignment:.leading,spacing:6){
            Text("Flight Recorder").font(.headline)
            Toggle("Record non-text diagnostics",isOn:Binding(get:{enabled},set:{v in FlightRecorderRuntime.shared.setEnabled(v);refresh()}))
            Text("Local rolling one-hour timing and event aggregates only. No words, key names, touch positions, or other app identity.").font(.caption)
            Button("Refresh report",action:refresh)
            ForEach(FlightRecorderAggregate.Stage.allCases,id:\.rawValue){ stage in
                let h=snapshot.timing[stage.rawValue]
                if let upper=h.percentileUpper(0.95){
                    Text("\(String(describing:stage)): \(h.count) samples · p95 ≤ \(upper, specifier:"%.1f") ms")
                }
            }
            Text("Globe contacts: \(snapshot.events[FlightRecorderAggregate.Event.switchRequest.rawValue]) · no swipe result: \(snapshot.events[FlightRecorderAggregate.Event.swipeNoResult.rawValue])")
            if snapshot.memorySamples>0{Text("Sampled footprint max: \(snapshot.sampledFootprintMaxMiB) MiB")}
            if let previous=FlightRecorderRuntime.shared.previous {
                Text(previous.closed ? "Previous checkpoint: close recorded" : "Previous checkpoint: no close recorded (cause unknown)").font(.caption)
            }
            if canCopy {
                Button("Copy redacted diagnostic report"){
                    guard let report=FlightRecorderRuntime.shared.export() else{return}
                    UIPasteboard.general.setItems([["public.utf8-plain-text":report]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(60)])
                    status="Copied locally for 60 seconds"
                }.disabled(!enabled)
            } else {
                Text("Copy requires existing keyboard Full Access. You can review timings here without enabling it.").font(.caption)
            }
            Button("Delete diagnostic data",role:.destructive){FlightRecorderRuntime.shared.clear();refresh();status="In-memory diagnostics cleared; saved checkpoint removal queued."}
            Text(status).font(.caption)
        }.font(.subheadline).onAppear(perform:refresh)
    }
}
