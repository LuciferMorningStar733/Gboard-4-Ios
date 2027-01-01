import SwiftUI
import UIKit

enum BoardTool:String,Codable,CaseIterable {
    case clipboard = "Clipboard", ai = "AI edits", write = "Write", translate = "Translate", info = "My info", shortcuts = "Shortcuts", gif = "GIF", emoji = "Emoji", height = "Height", hide = "Dismiss"
    var symbol:String {
        switch self {
        case .clipboard:return "doc.on.clipboard"
        case .write:return "pencil.and.sparkles"
        case .ai:return "sparkles"
        case .translate:return "translate"
        case .info:return "person.crop.rectangle"
        case .shortcuts:return "bolt"
        case .gif:return "photo.on.rectangle"
        case .emoji:return "face.smiling"
        case .height:return "arrow.up.and.down"
        case .hide:return "keyboard.chevron.compact.down"
        }
    }
}
enum Finish:String,Codable,CaseIterable { case drawn = "Drawn", frosted = "Frosted", clear = "Clear" }
enum Mode:String,Codable,CaseIterable { case theme = "Theme", auto = "Auto", light = "Light", dark = "Dark" }
enum Setup:String,Codable,CaseIterable { case phone = "Like iPhone", board = "GlassBoard", mine = "Mine" }
struct Options: Codable,Equatable {
    // Optional stable identifier preserves pre-shape profile decoding and
    // exports. Unknown future IDs fall back to Classic without losing data.
    var keyShape:String?
    var shapeStyle:KeyShapeStyle {
        get{KeyShapeStyle(rawValue:keyShape ?? "") ?? .classic}
        set{keyShape=newValue == .classic ? nil : newValue.rawValue}
    }
    var cursorStep:Double?
    var flickSymbols:Bool?
    var deleteDrag:Bool?
    var quiet:Bool?
    var mixed:Bool?
    var revisit:Bool?
    var numberRow=true, period=false, capitalize=false, undo=true, popup=true, click=false
    var hints=false, alternate=false, trackpad=true, trail=true, quickEmoji=false
    var leftMenu=true, showBar=true, suggestions=true, alwaysAI=true, highlight=true
    var animations=true, edge=true, warm=false, native=false, custom=false
    var hold=0.42, radius=7.5, size=21.0, barSize=17.0
    var emojiColumns=8, hue=0.56
    var finish=Finish.frosted, mode=Mode.theme, setup=Setup.mine
    var tools:[BoardTool] = [.clipboard,.ai,.translate]
    var stats=false, adapt=false, diagnostics=false
    var valid:Bool {
        (3...14).contains(cursorStep ?? 6) && (0.22...0.85).contains(hold) && (2...18).contains(radius) && (14...26).contains(size)
        && (12...21).contains(barSize) && (6...10).contains(emojiColumns) && (0...1).contains(hue)
        && tools.count==3 && Set(tools).count==3
    }
    func allowsGlass(_ state:ProcessInfo.ThermalState) -> Bool {
        state != .critical && (warm || state != .serious)
    }
    func theme(_ chosen:KeyboardTheme,dark:Bool) -> KeyboardTheme {
        if mode == .theme { return chosen }
        let night = mode == .auto ? dark : mode == .dark
        if !night { return chosen.isGlass ? .frost : .white }
        return chosen.isGlass ? (chosen.isLight ? .graphite : chosen) : .dark
    }
    // Preserve the existing slot IDs/widths and make percent easy to type.
    // Less frequent symbols remain available through explicit holds.
    static let quickHolds=["5":"%","%":"_","_":"Δ","/":"\\","+":"±"]
    // Keep the original straight quotes on tap. A normal hold selects the
    // first typographic alternate; holding 280 ms longer chooses the second.
    static let quoteHolds=["'":["’","‘"],"\"":["“","”"]]
    static func quoteAlternate(_ label:String,heldMilliseconds:Double,thresholdSeconds:Double)->String? {
        guard let choices=quoteHolds[label],heldMilliseconds.isFinite,thresholdSeconds.isFinite,
              thresholdSeconds>=0,heldMilliseconds>=thresholdSeconds*1000 else {return nil}
        return choices[heldMilliseconds-thresholdSeconds*1000>=280 ? 1:0]
    }
    // Preserve the order and timing of all existing period variants; single
    // ellipsis is appended and can also be chosen via accessibility actions.
    static let periodHolds=["...",",","?","!","…"]
    static func periodAlternate(heldMilliseconds:Double,thresholdSeconds:Double)->String? {
        guard heldMilliseconds.isFinite,thresholdSeconds.isFinite,thresholdSeconds>=0,
              heldMilliseconds>=thresholdSeconds*1000 else {return nil}
        let elapsed=max(0,heldMilliseconds-thresholdSeconds*1000)
        let index=Int(min(Double(periodHolds.count-1),elapsed/280))
        return periodHolds[index]
    }
    static let symbols=Dictionary(uniqueKeysWithValues:zip(Array("qwertyuiopasdfghjklzxcvbnm").map(String.init),
       ["%","`","~","=","[","]","<",">","{","}","@","#","₹","_","&","-","+","(",")","*","\"","'",":",";","!","?"]))
}
extension Profile {
    var options:Options {
        get { preferences ?? Options() }
        set { preferences = newValue }
    }
    mutating func choose(_ setup:Setup) {
        if setup == .mine {
            if let saved = mine { preferences = saved }
            options.setup = .mine
            return
        }
        if options.setup == .mine { mine = options }
        var next=options
        next.setup=setup
        next.numberRow=setup != .phone
        next.hints=setup == .board
        next.alternate=setup == .board
        next.period=setup == .phone
        next.capitalize=setup == .phone
        next.showBar=setup == .board
        next.radius=setup == .phone ? 6 : 7.5
        next.size=setup == .phone ? 23 : 21
        options=next
    }
    func layout(_ spec:LayoutSpec) -> LayoutSpec {
        let base = options.setup == .mine ? (geometry?.apply(spec) ?? spec) : spec
        let configured = base.arranged(options.setup == .mine ? customKeys : nil)
        guard !options.numberRow else { return configured }
        var pages = configured.pages
        // Only the letters page collapses. Keep all digits available via ?123.
        guard let source = pages["letters"] else { return configured }
        let kept = source.keys.filter { $0.kind != "digit" }
        let keys = kept.contains(where:{$0.y<0.30}) ? spec.keys(for:.letters).filter{$0.kind != "digit"} : kept
        guard let top = keys.map(\.y).min(), top>0.30 else { return configured }
        let scale = (1-0.18)/(1-top)
        let moved = keys.map { k in
            KeySpec(id:k.id,label:k.label,kind:k.kind,x:k.x,y:0.18+(k.y-top)*scale,w:k.w,h:k.h*scale,cx:k.cx,cy:0.18+(k.cy-top)*scale)
        }
        pages["letters"] = PageSpec(inferred:false,note:nil,keys:moved)
        return LayoutSpec(version:spec.version,referenceDevice:spec.referenceDevice,toolbarHeightRatio:spec.toolbarHeightRatio,toolbar:spec.toolbar,pages:pages)
    }
    var expansionValid:Bool {
        (shortcuts ?? [:]).count <= 100 && (shortcuts ?? [:]).allSatisfy { Self.allowed($0.key) && !$0.value.isEmpty && $0.value.count<=256 }
    }
    mutating func resetStyle() {
        let hue=options.hue
        theme = .frost
        glass = true
        glassStrength = nil
        hapticStrength = nil
        var o=options
        o.custom=false; o.native=false; o.edge=true; o.finish = .frosted; o.mode = .theme
        o.hue=hue; o.size=21; o.barSize=17; o.radius=7.5; o.shapeStyle = .classic; o.animations=true; o.click=false
        o.highlight=true; o.warm=false; o.popup=true
        options=o
    }
}

struct TapPoint {
    let id:String
    let x:Double
    let y:Double
}
struct TapCloud:Codable {
    var bins:[Int:Int]=[:]
    var count=0
    var x=0.0, y=0.0
    // Estimate each axis independently from the existing bounded heat map.
    func reliability(horizontal:Bool)->Double {
        guard count>=24 else {return 1}
        var v=0.0
        for (bin,n) in bins {
            let centre=Double(horizontal ? bin%13 : bin/13)/10-0.6
            let residual=centre-(horizontal ? x:y)
            v+=residual*residual*Double(n)
        }
        return max(0.35,min(1,0.05/max(0.001,v/Double(count))))
    }
    mutating func add(_ point:TapPoint) {
        let dx=min(0.6,max(-0.6,point.x)), dy=min(0.6,max(-0.6,point.y))
        count+=1
        x+=(dx-x)/Double(min(200,count))
        y+=(dy-y)/Double(min(200,count))
        let i=Int(((dx+0.6)*10).rounded()), j=Int(((dy+0.6)*10).rounded())
        bins[j*13+i,default:0]+=1
    }
}
struct RouteCounts:Codable {
    var total=0, neural=0, sparse=0, empty=0, fast=0, dense=0, protected=0, uncertain=0, attempted=0
    var milliseconds=0.0
    mutating func add(_ bits:UInt32, samples:Int, elapsed:Double, missed:Bool) {
        if total >= 1000000 { self=RouteCounts() }
        total+=1
        if bits & 64 != 0 { neural+=1 }
        if bits & 32 != 0 { attempted+=1 }
        if bits & 16 != 0 { uncertain+=1 }
        if bits & 12 != 0 { protected+=1 }
        if bits & 2 != 0 { fast+=1 }
        if bits & 1 != 0 { dense+=1 }
        if samples<14 { sparse+=1 }
        if missed { empty+=1 }
        milliseconds+=elapsed
    }
}
// Counts and durations only: no keystrokes, words, touch coordinates,
// exact timestamps, host identity or cursor data are recorded here.
enum InputLatencyStage:String,CaseIterable {
    case feedback, contactDuration, orderedRelease, beforeInsert, proxyInsert, swipeBarrier
    var label:String {
        switch self {
        case .feedback:return "Touch-down handling"
        case .contactDuration:return "Finger contact before release"
        case .orderedRelease:return "Release to ordered delivery"
        case .beforeInsert:return "Before literal insertion"
        case .proxyInsert:return "Host insertion call"
        case .swipeBarrier:return "Waiting for swipe result"
        }
    }
}
struct LatencyBucket:Codable,Equatable {
    var samples=0, overFrame=0, over50ms=0
    var totalMs=0.0, peakMs=0.0
    var meanMs:Double {samples>0 ? totalMs/Double(samples):0}
    var valid:Bool {
        (0...1_000_000).contains(samples) && (0...samples).contains(overFrame) &&
        (0...overFrame).contains(over50ms) && (0...60_000).contains(peakMs) &&
        (0...60_000*Double(samples)).contains(totalMs)
    }
    mutating func add(_ ms:Double) {
        guard ms.isFinite,(0...60_000).contains(ms) else {return}
        if !valid || samples>=1_000_000 { self=LatencyBucket() }
        samples+=1
        totalMs+=ms
        peakMs=max(peakMs,ms)
        if ms>16.67 {overFrame+=1}
        if ms>50 {over50ms+=1}
    }
    mutating func merge(_ other:Self) {
        guard other.valid,other.samples>0 else {return}
        if !valid || samples+other.samples>1_000_000 {self=other;return}
        samples+=other.samples
        overFrame+=other.overFrame
        over50ms+=other.over50ms
        totalMs+=other.totalMs
        peakMs=max(peakMs,other.peakMs)
    }
}
struct InputLatencyCounts:Codable,Equatable {
    var stages:[String:LatencyBucket]=[:]
    var echoChecks=0, echoMatches=0
    var valid:Bool {
        (0...1_000_000).contains(echoChecks) && (0...echoChecks).contains(echoMatches) &&
        stages.count<=InputLatencyStage.allCases.count &&
        stages.allSatisfy{InputLatencyStage(rawValue:$0.key) != nil && $0.value.valid}
    }
    mutating func add(_ stage:InputLatencyStage,ms:Double) {
        guard ms.isFinite,(0...60_000).contains(ms) else {return}
        stages[stage.rawValue,default:LatencyBucket()].add(ms)
    }
    mutating func recordEchoMatch(_ matched:Bool) {
        if !valid || echoChecks>=1_000_000 {echoChecks=0;echoMatches=0}
        echoChecks+=1
        if matched {echoMatches+=1}
    }
    mutating func merge(_ other:Self) {
        guard other.valid else {return}
        if !valid { self=InputLatencyCounts() }
        if echoChecks+other.echoChecks>1_000_000 {echoChecks=0;echoMatches=0}
        echoChecks+=other.echoChecks
        echoMatches+=other.echoMatches
        for (name,bucket) in other.stages { stages[name,default:LatencyBucket()].merge(bucket) }
    }
}
// Local extension-only process samples. No input text, identities, host app
// names, exact timestamps or network requests. RSS and task physical footprint
// are different metrics; maxima below are sampled, not guaranteed true peaks.
enum ExtensionMemoryStage:String,CaseIterable {
    case typing, emojiGIF, otherDrawer
    var label:String {
        switch self {
        case .typing:return "Typing / drawer closed"
        case .emojiGIF:return "Emoji / GIF drawer"
        case .otherDrawer:return "Other drawer"
        }
    }
}
struct ExtensionMemoryBucket:Codable,Equatable {
    var samples=0
    var lastRSS:UInt64=0, lastFootprint:UInt64=0
    var peakRSS:UInt64=0, peakFootprint:UInt64=0
    private static let maxBytes:UInt64=8*1024*1024*1024
    var valid:Bool {
        (0...1_000_000).contains(samples) && lastRSS<=peakRSS && lastFootprint<=peakFootprint &&
        peakRSS<=Self.maxBytes && peakFootprint<=Self.maxBytes &&
        (samples>0 ? lastRSS>0 && lastFootprint>0 : peakRSS==0 && peakFootprint==0)
    }
    mutating func add(rss:UInt64,footprint:UInt64) {
        guard rss>0,footprint>0,rss<=Self.maxBytes,footprint<=Self.maxBytes else{return}
        if !valid || samples>=1_000_000 { self=ExtensionMemoryBucket() }
        samples+=1
        lastRSS=rss;lastFootprint=footprint
        peakRSS=max(peakRSS,rss);peakFootprint=max(peakFootprint,footprint)
    }
    mutating func merge(_ other:Self) {
        guard other.valid,other.samples>0 else{return}
        if !valid || samples+other.samples>1_000_000 {self=other;return}
        samples+=other.samples
        lastRSS=other.lastRSS;lastFootprint=other.lastFootprint
        peakRSS=max(peakRSS,other.peakRSS);peakFootprint=max(peakFootprint,other.peakFootprint)
    }
}
struct ExtensionMemoryCounts:Codable,Equatable {
    var osVersion:String
    var simulator:Bool
    var stages:[String:ExtensionMemoryBucket]=[:]
    var valid:Bool {
        !osVersion.isEmpty && osVersion.utf8.count<=32 &&
        osVersion.utf8.allSatisfy { (48...57).contains($0) || $0==46 } &&
        stages.count<=ExtensionMemoryStage.allCases.count &&
        stages.allSatisfy { ExtensionMemoryStage(rawValue:$0.key) != nil && $0.value.valid }
    }
    mutating func add(_ stage:ExtensionMemoryStage,rss:UInt64,footprint:UInt64) {
        guard valid else{return}
        stages[stage.rawValue,default:ExtensionMemoryBucket()].add(rss:rss,footprint:footprint)
    }
    mutating func merge(_ other:Self) {
        guard other.valid else{return}
        if !valid || osVersion != other.osVersion || simulator != other.simulator {self=other;return}
        for (name,bucket) in other.stages { stages[name,default:ExtensionMemoryBucket()].merge(bucket) }
    }
}

struct LocalCounts:Codable {
    var routes:RouteCounts?
    // Optional for backward-compatible decoding of existing local diagnostics.
    var guardedRollovers:Int?
    var inputLatency:InputLatencyCounts?
    var extensionMemory:ExtensionMemoryCounts?
    var taps=0, swipes=0, words=0, corrections=0, undos=0, stalls=0, launches=0
    var worst=0.0
    var keys:[String:TapCloud]=[:]
    var letters=TapCloud()
    mutating func accept(_ points:[TapPoint]) {
        for p in points {
            keys[p.id,default:TapCloud()].add(p)
            if p.id != "space" { letters.add(p) }
        }
    }
    // Estimate thumb bias by physical side, including after a layout swap.
    // Reuse aggregate bins so existing maps work and there is no new raw log.
    func correction(for id:String, left:Bool, leftKeys:Set<String>)->CGPoint {
        guard letters.count>=30 else {return .zero}
        var n=0.0, x=0.0, y=0.0
        for (name,data) in keys where name != "space" && leftKeys.contains(name)==left {
            let weight=Double(min(80,data.count))
            n+=weight
            x+=data.x*weight
            y+=data.y*weight
        }
        let fallback=offset(space:false)
        guard n>=16 else {return fallback}
        let local=keys[id] ?? TapCloud()
        let weight=Double(min(80,local.count))
        func blend(_ side:Double,_ key:Double)->CGFloat {
            let v=(side/n*24+key*weight)/(24+weight)
            return CGFloat(min(1.0/3,max(-1.0/3,v)))
        }
        return CGPoint(x:blend(x,local.x)*CGFloat(local.reliability(horizontal:true)),y:blend(y,local.y)*CGFloat(local.reliability(horizontal:false)))
    }
    func offset(space:Bool)->CGPoint {
        let data = space ? keys["space"] ?? TapCloud() : letters
        guard data.count>=30 else { return .zero }
        return CGPoint(x:min(1.0/3,max(-1.0/3,data.x)),y:min(1.0/3,max(-1.0/3,data.y)))
    }
}
final class Metrics:ObservableObject {
    static let shared=Metrics()
    private let key="gb.private.counts"
    @Published var value:LocalCounts
    private var scheduled=false
    // Buffer timing samples for the existing periodic save so enabling
    // diagnostics doesn't publish a SwiftUI model change on every tap.
    private var pendingLatency=InputLatencyCounts()
    private var pendingMemory:ExtensionMemoryCounts?
    func recordExtensionMemory(_ stage:ExtensionMemoryStage,rss:UInt64,footprint:UInt64,osVersion:String,simulator:Bool) {
        if pendingMemory?.osVersion != osVersion || pendingMemory?.simulator != simulator {
            pendingMemory=ExtensionMemoryCounts(osVersion:osVersion,simulator:simulator)
        }
        pendingMemory?.add(stage,rss:rss,footprint:footprint)
        schedule()
    }
    func recordLatency(_ stage:InputLatencyStage,ms:Double) {
        pendingLatency.add(stage,ms:ms)
        schedule()
    }
    func recordEchoMatch(_ matched:Bool) {
        pendingLatency.recordEchoMatch(matched)
        schedule()
    }
    init(){
        value=UserDefaults.standard.data(forKey:key).flatMap { try? JSONDecoder().decode(LocalCounts.self,from:$0) } ?? LocalCounts()
    }
    func schedule(){
        guard !scheduled else { return }
        scheduled=true
        DispatchQueue.main.asyncAfter(deadline:.now()+2) { [weak self] in self?.save() }
    }
    func save(){
        scheduled=false
        if !pendingLatency.stages.isEmpty || pendingLatency.echoChecks>0 {
            var merged=value.inputLatency ?? InputLatencyCounts()
            merged.merge(pendingLatency)
            pendingLatency=InputLatencyCounts()
            value.inputLatency=merged
        }
        if let memory=pendingMemory,memory.valid,!memory.stages.isEmpty {
            var merged=value.extensionMemory ?? ExtensionMemoryCounts(osVersion:memory.osVersion,simulator:memory.simulator)
            merged.merge(memory)
            pendingMemory=nil
            value.extensionMemory=merged
        }
        UserDefaults.standard.set(try? JSONEncoder().encode(value),forKey:key)
    }
    func resetCounters(){
        pendingLatency=InputLatencyCounts()
        pendingMemory=nil
        let keys=value.keys, letters=value.letters
        var reset=LocalCounts(); reset.keys=keys; reset.letters=letters
        value=reset;save()
    }
    func resetExtensionMemory(){
        pendingMemory=nil
        value.extensionMemory=nil
        save()
    }
    func resetMap(){
        value.keys=[:]; value.letters=TapCloud(); save()
    }
}

extension LocalCounts {
    var export:String {
        "GBMap-"+((try? JSONEncoder().encode(self)) ?? Data()).base64EncodedString()
    }
    static func read(_ code:String)->LocalCounts? {
        guard code.hasPrefix("GBMap-"),code.utf8.count<100000,
              let data=Data(base64Encoded:String(code.dropFirst(6))),
              let value=try? JSONDecoder().decode(Self.self,from:data),
              [value.taps,value.swipes,value.words,value.corrections,value.undos,value.stalls,value.launches].allSatisfy({(0...1000000000).contains($0)}),
              (0...10000000).contains(value.worst),value.keys.count<=27 else { return nil }
        if let r=value.routes {
            guard (0...1000000).contains(r.total), (0...1e12).contains(r.milliseconds),
                  [r.neural,r.sparse,r.empty,r.fast,r.dense,r.protected,r.uncertain,r.attempted].allSatisfy({(0...r.total).contains($0)}) else {return nil}
        }
        guard value.inputLatency?.valid != false,
              value.extensionMemory?.valid != false,
              value.guardedRollovers.map({(0...1_000_000).contains($0)}) != false else {return nil}
        let ids=Set(LayoutSpec.loadBundled().keys(for:.letters).map(\.id))
        guard Set(value.keys.keys).isSubset(of:ids) else {return nil}
        for cloud in Array(value.keys.values)+[value.letters] {
            guard abs(cloud.x)<=0.61,abs(cloud.y)<=0.61,(0...1000000000).contains(cloud.count),
                  cloud.bins.allSatisfy({(0...168).contains($0.key) && (1...1000000000).contains($0.value)}) else {return nil}
        }
        return value
    }
}
