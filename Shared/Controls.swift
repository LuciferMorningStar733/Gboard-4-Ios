import SwiftUI

enum ControlGroup:String,CaseIterable,Identifiable {
    case typing="Typing", layout="Size, shape, rows and keys", hold="Long press and gestures", emoji="Emoji", bar="Suggestion bar and toolbar", style="Keys and Liquid Glass", effects="Effects, sound and haptics", data="Statistics and diagnostics"
    var id:String { rawValue }
    var icon:String {
        switch self {
        case .typing:return "textformat"
        case .layout:return "keyboard"
        case .hold:return "hand.tap"
        case .emoji:return "face.smiling"
        case .bar:return "rectangle.split.3x1"
        case .style:return "drop"
        case .effects:return "waveform"
        case .data:return "chart.bar"
        }
    }
    var keywords:String {
        switch self {
        case .typing:return "autocorrect undo quick period capitalize learning"
        case .layout:return "number row height hints radius corners keyboard setup key shape rounded capsule oval circle soft square squared"
        case .hold:return "swipe typing delay symbol cursor space trackpad"
        case .emoji:return "quick recent columns"
        case .bar:return "menu left default toolbar ai copilot clipboard gif font"
        case .style:return "dark light auto custom colour font glass edge heat clear frosted drawn native key shape rounded capsule oval circle soft square squared"
        case .effects:return "sound click animations feedback popups"
        case .data:return "where you tap taps heat map offset adaptive statistics diagnostics stalls reset"
        }
    }
}

struct Controls:View {
    @ObservedObject var profile:LocalProfile
    let group:ControlGroup
    private var opt:Binding<Options>{ $profile.value.options }
    private func flag(_ path:WritableKeyPath<Options,Bool?>,_ fallback:Bool=false)->Binding<Bool>{
        Binding(get:{profile.value.options[keyPath:path] ?? fallback},set:{profile.value.options[keyPath:path]=$0})
    }
    var body:some View {
        VStack(alignment:.leading,spacing:13) {
            switch group {
            case .typing:
                Toggle("Autocorrect",isOn:$profile.value.correct)
                Toggle("Revert autocorrect on Backspace",isOn:opt.undo)
                Toggle("Recheck the last swipe",isOn:flag(\.revisit,false))
                Text("For consecutive swipes only. Backspace restores the first word. Requires autocorrect, learning and undo.").font(.caption)
                Toggle("Quick period • double space",isOn:opt.period)
                Toggle("Auto capitalize sentences",isOn:opt.capitalize)
                Toggle("English + Hinglish + Roman Telugu",isOn:flag(\.mixed,true))
                Toggle("Learn words and pairs",isOn:$profile.value.learn)
            case .layout:
                Picker("Setup",selection:Binding(get:{profile.value.options.setup},set:{ profile.value.choose($0) })) {
                    ForEach(Setup.allCases,id:\.self){ Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
                Text("Mine restores your saved key arrangement and options. The iPhone preset keeps digits under ?123.").font(.caption)
                Toggle("Number row on letters",isOn:opt.numberRow)
                Toggle("Show alternate symbols",isOn:opt.hints)
                Text("Corner radius  \(Int(profile.value.options.radius)) pt")
                Slider(value:opt.radius,in:2...18,step:1)
                    .disabled(profile.value.options.shapeStyle != .classic)
                if profile.value.options.shapeStyle != .classic {
                    Text("Corner radius applies to Classic Rounded keys. Choose Key shape in Appearance below.").font(.caption)
                }
                Text("Key font  \(Int(profile.value.options.size)) pt")
                Slider(value:opt.size,in:14...26,step:1)
            case .hold:
                Toggle("Swipe typing",isOn:$profile.value.swipe)
                Toggle("Draw swipe trail",isOn:opt.trail)
                Toggle("Hold Space to move cursor",isOn:opt.trackpad)
                Text("Space trackpad • \(Int(profile.value.options.cursorStep ?? 6)) pt per character")
                Slider(value:Binding(get:{profile.value.options.cursorStep ?? 6},set:{profile.value.options.cursorStep=$0}),in:3...14,step:1)
                Toggle("Drag Delete left for words",isOn:flag(\.deleteDrag,true))
                Text("Slide back before lifting to keep the words.").font(.caption)
                Toggle("Flick down for symbols",isOn:flag(\.flickSymbols))
                Text("Flick straight down on a letter outside a typing burst.").font(.caption)
                Toggle("Hold letters for symbols",isOn:opt.alternate)
                Text("Hold delay  \(Int((profile.value.options.hold*1000).rounded())) ms")
                Slider(value:opt.hold,in:0.22...0.85,step:0.01)
                Text("With symbols off, hold supported letters for accents. Hold longer to cycle.").font(.caption)
            case .emoji:
                Toggle("Quick emoji • insert most recent",isOn:opt.quickEmoji)
                Text("Hold the smiley to open the full picker. The globe stays available.").font(.caption)
                Stepper("Columns  \(profile.value.options.emojiColumns)",value:opt.emojiColumns,in:6...10)
                Button("Clear recent emoji",role:.destructive){ UserDefaults.standard.removeObject(forKey:"recentEmoji") }
            case .bar:
                Toggle("Quiet toolbar",isOn:flag(\.quiet))
                Text("Keep just tools, settings and globe at rest.").font(.caption)
                Toggle("Show suggestions",isOn:opt.suggestions)
                Toggle("Default toolbar at rest",isOn:opt.showBar)
                Toggle("Menu button on left",isOn:opt.leftMenu)
                Toggle("Keep AI visible while typing",isOn:opt.alwaysAI)
                Toggle("Highlight best candidate",isOn:opt.highlight)
                Text("Suggestion size  \(Int(profile.value.options.barSize)) pt")
                Slider(value:opt.barSize,in:12...21,step:1)
                ForEach(0..<3,id:\.self) { index in
                    Picker("Tool \(index+1)",selection:Binding(get:{profile.value.options.tools[index]},set:{ tool in
                        var o=profile.value.options
                        if let other=o.tools.firstIndex(of:tool){ o.tools.swapAt(index,other) }
                        else { o.tools[index]=tool }
                        profile.value.options=o
                    })) { ForEach(BoardTool.allCases,id:\.self){Text($0.rawValue).tag($0)} }
                }
            case .style:
                Picker("Light and dark",selection:opt.mode) {
                    ForEach(Mode.allCases,id:\.self){Text($0.rawValue).tag($0)}
                }
                Toggle("Native colours and font",isOn:opt.native).onChange(of:profile.value.options.native){_,on in if on {profile.value.options.custom=false}}
                Toggle("Custom key tint",isOn:opt.custom).onChange(of:profile.value.options.custom){_,on in if on {profile.value.options.native=false}}
                if profile.value.options.custom {
                    Slider(value:opt.hue,in:0...1).tint(Color(hue:profile.value.options.hue,saturation:0.83,brightness:0.9))
                    .accessibilityLabel("Tint hue")
                }
                Toggle("Liquid Glass keys",isOn:Binding(get:{profile.value.activeTheme.isGlass},set:{ on in
                    let light=profile.value.activeTheme.isLight
                    profile.value.theme = on ? (light ? .frost : .graphite) : (light ? .white : .dark)
                    profile.value.glass=on
                }))
                Picker("Glass rendering",selection:opt.finish) {
                    ForEach(Finish.allCases,id:\.self){ Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
                if profile.value.options.finish == .drawn { Toggle("Glass edge",isOn:opt.edge) }
                else {Text("iOS draws the glass edges. Clear lets more colour through.").font(.caption)}
                Toggle("Keep glass when warm",isOn:opt.warm)
                Text("Critical thermal state and accessibility preferences always disable transparency.").font(.caption)
                Button("Reset style and effects",role:.destructive){ profile.value.resetStyle() }
            case .effects:
                Toggle("Key pop-ups",isOn:opt.popup)
                Toggle("Press animation",isOn:opt.animations)
                Toggle("Key click sounds",isOn:opt.click)
                Text("iOS can suppress sound or vibration.").font(.caption)
                Toggle("Key haptic feedback",isOn:Binding(get:{ (profile.value.hapticStrength ?? 0.6)>0 },set:{ profile.value.hapticStrength=$0 ? 0.6 : 0 }))
                Slider(value:Binding(get:{profile.value.hapticStrength ?? 0.6},set:{profile.value.hapticStrength=$0}),in:0...1,step:0.1).accessibilityLabel("Haptic strength")
            case .data:
                Toggle("Local typing statistics",isOn:opt.stats)
                Toggle("Adaptive tap map",isOn:opt.adapt)
                Toggle("Measure stalls, input timing, routing and memory",isOn:opt.diagnostics)
                TapReport(profile:profile)
            }
        }.buttonStyle(.borderless)
    }
}

struct TapReport:View {
    @ObservedObject var profile:LocalProfile
    @ObservedObject private var metrics=Metrics.shared
    @State private var status=""
    @State private var dots=false
    private let layout=LayoutSpec.loadBundled()
    private func offsetText(_ space:Bool)->String {
        let p=metrics.value.offset(space:space)
        return "\(Int((100*p.x).rounded()))% right, \(Int((100*p.y).rounded()))% down"
    }
    var body:some View {
        let data=metrics.value
        let keys=profile.value.layout(layout).keys(for:.letters).filter{$0.kind == "char" || $0.id=="space"}
        VStack(alignment:.leading,spacing:10){
            if Bundle.main.bundleURL.pathExtension=="app" {
                Text("Import the keyboard’s local counts here or view them live from its gear.").font(.caption)
                Button("Import copied statistics") {
                    if let data=LocalCounts.read(UIPasteboard.general.string ?? "") {
                        metrics.value=data;metrics.save();status="Snapshot imported"
                    } else {status="Copy statistics in the keyboard first."}
                }
            }
            Text(status)
            Text("Where you tap").font(.headline)
            Picker("Display",selection:$dots){Text("Keys").tag(false);Text("Taps").tag(true)}.pickerStyle(.segmented)
            Canvas { ctx,size in
                let minY=keys.map(\.y).min() ?? 0
                let h=size.height/(1-minY)
                for (i,k) in keys.enumerated() {
                    let r=k.rect(in:CGRect(x:0,y:0,width:size.width,height:h)).offsetBy(dx:0,dy:-minY*h)
                    let cloud=data.keys[k.id] ?? TapCloud()
                    let colour:[Color]=[.teal,.pink,.orange,.blue]
                    ctx.stroke(Path(roundedRect:r,cornerRadius:4),with:.color(.gray.opacity(0.5)))
                    if dots {
                        for (bin,n) in cloud.bins {
                            let x=r.midX+(CGFloat(bin%13)/10-0.6)*r.width
                            let y=r.midY+(CGFloat(bin/13)/10-0.6)*r.height
                            let d=min(8,3+sqrt(CGFloat(n)))
                            ctx.fill(Path(ellipseIn:CGRect(x:x-d/2,y:y-d/2,width:d,height:d)),with:.color(colour[i%4].opacity(0.75)))
                        }
                    }
                    let observed=r.offsetBy(dx:cloud.x*r.width,dy:cloud.y*r.height)
                    if !dots { ctx.fill(Path(roundedRect:observed.insetBy(dx:1,dy:1),cornerRadius:4),with:.color(.teal.opacity(cloud.count>0 ? 0.75 : 0.12))) }
                    if !dots || cloud.count>=5 {
                        ctx.draw(Text(dots ? "+" : (k.id=="space" ? "␣":k.label)).font(.caption.bold()),at:CGPoint(x:observed.midX,y:observed.midY))
                    }
                }
            }.frame(height:150)
            Text("Accepted taps  \(data.letters.count + (data.keys["space"]?.count ?? 0))")
            Text("Letters  "+offsetText(false))
            Text("Space  "+offsetText(true))
            Text("Each dot groups nearby taps. The cross appears after five samples. After 30 taps, the two sides learn separately. Each key can adjust by up to one third of its width and height. No tap order or text is stored in this map.").font(.caption)
            if let r=data.routes, r.total>0 {
                Text("Neural swipes \(r.neural)/\(r.total) · \(r.sparse) under 14 points · \(r.empty) empty")
                Text("Mean decode \(r.milliseconds / Double(r.total), specifier: "%.1f") ms · \(r.fast) fast · \(r.dense) dense")
            }
            Button("Reset tap map",role:.destructive){metrics.resetMap()}
            Text("Typing statistics").font(.headline)
            Text("\(data.taps) taps • \(data.words) words • \(data.swipes) swipes")
            Text("\(data.corrections) corrections • \(data.undos) undone")
            Text("Diagnostics").font(.headline)
            Text("\(data.launches) sessions • \(data.stalls) stalls over 150 ms • \(Int(data.worst*1000)) ms worst delay")
            Text("Rapid rollovers protected: \(data.guardedRollovers ?? 0)")
            if let latency=data.inputLatency {
                ForEach(InputLatencyStage.allCases,id:\.self) { stage in
                    if let bucket=latency.stages[stage.rawValue],bucket.samples>0 {
                        Text("\(stage.label): \(bucket.meanMs, specifier: "%.1f") ms avg · \(bucket.peakMs, specifier: "%.1f") ms max · \(bucket.overFrame)/\(bucket.samples) over 16.7 ms")
                    }
                }
                if latency.echoChecks>0 {
                    Text("Immediate proxy context matches: \(latency.echoMatches)/\(latency.echoChecks)")
                }
                Text("Finger contact uses UIKit's touch timestamps. The other stages measure keyboard processing and proxy calls, not physical haptic onset or host text rendering. Context mismatches may also be caused by bounded or unavailable host text. Only aggregate timings are stored.").font(.caption)
            }
            Text("Keyboard extension memory").font(.headline)
            if let memory=data.extensionMemory,memory.valid {
                Text("iOS \(memory.osVersion) · \(memory.simulator ? "Simulator" : "Device")")
                ForEach(ExtensionMemoryStage.allCases,id:\.self) { stage in
                    if let sample=memory.stages[stage.rawValue],sample.samples>0 {
                        Text("\(stage.label) · \(sample.samples) samples").font(.caption.bold())
                        Text("RSS: \(Double(sample.lastRSS)/1048576, specifier: "%.1f") MiB last · \(Double(sample.peakRSS)/1048576, specifier: "%.1f") sampled max")
                        Text("Physical footprint: \(Double(sample.lastFootprint)/1048576, specifier: "%.1f") MiB last · \(Double(sample.peakFootprint)/1048576, specifier: "%.1f") sampled max")
                    }
                }
                Text("Samples only while keyboard diagnostics are on. A sampled maximum can miss a transient peak. Simulator memory is not a physical iPhone result. Only aggregate byte counts, stage, OS and sample count are stored.").font(.caption)
            } else {
                Text("Enable diagnostics in the keyboard and type or open its emoji/GIF drawer; no samples yet.").font(.caption)
            }
            if data.extensionMemory != nil {
                Button("Reset memory samples"){ metrics.resetExtensionMemory() }
            }
            Button("Reset counters",role:.destructive){ metrics.resetCounters() }
        }.font(.subheadline)
    }
}
