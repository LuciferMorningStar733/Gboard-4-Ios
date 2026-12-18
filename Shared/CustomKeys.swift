import SwiftUI

// Position and key identity are independent. Move the action, label and VoiceOver identity together.
struct KeyArrangement: Codable, Equatable {
    var order: [String]
    var widths: [CGFloat]
    var replacements: [String:String] = [:]

    init(_ slots:[KeySpec]) {
        order = slots.map(\.id)
        widths = slots.map(\.w)
    }

    static let extras = Array("₹$€£¥@#%&*+-=/\\|()[]{}<>_~^:;!?.,'’\"…•°×÷π©®™😀😂🔥❤️👍🙏").map { String($0) }
    static func editable(_ k:KeySpec) -> Bool {
        k.kind == "symbol" || k.id.hasPrefix("punct_") || k.id.hasPrefix("op_") || ["sym_eq","sym_pct"].contains(k.id)
    }

    func valid(_ slots:[KeySpec]) -> Bool {
        guard order.count == slots.count, widths.count == slots.count,
              Set(order) == Set(slots.map(\.id)), widths.allSatisfy({ $0.isFinite && $0 >= 0.073 && $0 <= 0.75 }),
              replacements.allSatisfy({ pair in
                  Self.extras.contains(pair.value) && slots.contains { $0.id == pair.key && Self.editable($0) }
              }) else { return false }
        for row in Set(slots.map(\.cy)) {
            let total = slots.indices.filter { slots[$0].cy == row }.reduce(CGFloat.zero) { $0 + widths[$1] - slots[$1].w }
            if abs(total) > 0.00001 { return false }
        }
        return true
    }

    func rendered(_ slots:[KeySpec]) -> [KeySpec] {
        guard valid(slots), self != KeyArrangement(slots) else { return slots }
        var shifts = [CGFloat:CGFloat]()
        return slots.indices.map { i in
            let slot = slots[i]
            let key = slots.first { $0.id == order[i] } ?? slot
            let x = slot.x + shifts[slot.cy,default:0]
            let width = widths[i]
            shifts[slot.cy,default:0] += width - slot.w
            let newLabel = replacements[key.id]
            return KeySpec(id:key.id,label:newLabel ?? key.label,kind:newLabel == nil ? key.kind : "symbol",
                           x:x,y:slot.y,w:width,h:slot.h,cx:x+width/2,cy:slot.cy)
        }
    }

    mutating func adjust(_ index:Int, by delta:CGFloat, slots:[KeySpec]) {
        guard slots.indices.contains(index) else { return }
        let row = slots.indices.filter { slots[$0].cy == slots[index].cy && $0 != index }
        guard let other = row.sorted(by:{ abs($0-index)<abs($1-index) }).first(where:{ delta < 0 || widths[$0] > 0.0741 }) else { return }
        let change = min(widths[other]-0.074,max(0.074-widths[index],delta))
        widths[index] += change
        widths[other] -= change
    }
}

extension Profile {
    func validLayouts(_ spec:LayoutSpec) -> Bool {
        (customKeys ?? [:]).allSatisfy { name,setting in
            guard let page = KeyboardPage(rawValue:name) else { return false }
            return setting.valid((geometry?.apply(spec) ?? spec).keys(for:page))
        }
    }
}

extension LayoutSpec {
    func arranged(_ overrides:[String:KeyArrangement]?) -> LayoutSpec {
        guard let overrides, !overrides.isEmpty else { return self }
        var result = pages
        for (name,setting) in overrides {
            guard let page = pages[name] else { continue }
            result[name] = PageSpec(inferred:page.inferred,note:page.note,keys:setting.rendered(page.keys))
        }
        return LayoutSpec(version:version,referenceDevice:referenceDevice,toolbarHeightRatio:toolbarHeightRatio,toolbar:toolbar,pages:result)
    }
}

struct KeyEditor: View {
    @ObservedObject var profile:LocalProfile
    let done: () -> Void
    @State private var page = KeyboardPage.letters
    @State private var selected:Int?
    @State private var dragging:Int?
    @State private var target:Int?
    @State private var position:CGPoint = .zero
    @State private var undo:[KeyArrangement] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let spec = LayoutSpec.loadBundled()
    private var slots:[KeySpec] { (profile.value.geometry?.apply(Self.spec) ?? Self.spec).keys(for:page) }
    private var current:KeyArrangement { profile.value.customKeys?[page.rawValue] ?? KeyArrangement(slots) }
    private func save(_ value:KeyArrangement,remember:Bool = true) {
        guard value.valid(slots), value != current else { return }
        if remember { undo = Array((undo+[current]).suffix(30)) }
        var overrides = profile.value.customKeys ?? [:]
        overrides[page.rawValue] = value == KeyArrangement(slots) ? nil : value
        profile.value.customKeys = overrides.isEmpty ? nil : overrides
    }
    private func pick(_ index:Int) {
        if let source = selected, source != index {
            var edit = current
            edit.order.swapAt(source,index)
            save(edit)
            selected = nil
        } else { selected = selected == index ? nil : index }
    }
    private func resize(_ delta:CGFloat) {
        guard let selected else { return }
        var edit = current
        edit.adjust(selected,by:delta,slots:slots)
        save(edit)
    }
    private func label(_ k:KeySpec) -> String {
        switch k.id {
        case "shift": return "⇧"
        case "backspace": return "⌫"
        case "space": return "␣"
        case "return_action": return "↵"
        case "mode_emoji": return "☺"
        default: return k.label
        }
    }
    private func changeSymbol(_ text:String?,at index:Int) {
        var edit = current
        edit.replacements[edit.order[index]] = text
        save(edit)
    }
    private var actions:some View {
        HStack(spacing:10) {
            Button("Undo") { if let old = undo.popLast() { save(old,remember:false); selected = nil } }.disabled(undo.isEmpty)
            Button("Reset") { save(KeyArrangement(slots)); selected = nil }
            Spacer(minLength:0)
            if let i = selected {
                let key = current.rendered(slots)[i]
                if KeyArrangement.editable(key) {
                    Menu("Symbol") {
                        Button("Original") { changeSymbol(nil,at:i) }
                        ForEach(KeyArrangement.extras,id:\.self) { symbol in
                            Button(symbol) { changeSymbol(symbol,at:i) }
                        }
                    }
                }
                Button("−") { resize(-0.012) }.accessibilityLabel("Narrow key")
                Button("+") { resize(0.012) }.accessibilityLabel("Widen key")
            } else {
                Text("Drag or tap two keys").lineLimit(1).minimumScaleFactor(0.65).foregroundStyle(.secondary)
            }
            Button("Done",action:done).fontWeight(.semibold)
        }.font(.caption).buttonStyle(.borderless).padding(.horizontal,6).frame(height:26)
    }
    var body:some View {
        VStack(spacing:3) {
            Picker("Page",selection:$page) {
                Text("ABC").tag(KeyboardPage.letters)
                Text("?123").tag(KeyboardPage.symbols)
                Text("More").tag(KeyboardPage.symbols2)
                Text("Pad").tag(KeyboardPage.numpad)
            }.pickerStyle(.segmented).onChange(of:page) { _,_ in
                selected = nil; dragging = nil; target = nil; undo = []
            }
            GeometryReader { geo in
                let keys = current.rendered(slots)
                let ratio = Self.spec.toolbarHeightRatio
                let height = geo.size.height/(1-ratio)
                let box = CGRect(x:0,y:-height*ratio,width:geo.size.width,height:height)
                ZStack(alignment:.topLeading) {
                    ForEach(keys.indices,id:\.self) { i in
                        let key = keys[i]
                        let r = key.rect(in:box)
                        let focused = selected == i || target == i
                        Text(label(key))
                            .font(.system(size:min(17,r.height*0.7),weight:.medium))
                            .minimumScaleFactor(0.5).lineLimit(2)
                            .frame(width:r.width,height:r.height)
                            .background(focused ? Color.indigo : Color.secondary.opacity(0.25),in:RoundedRectangle(cornerRadius:5))
                            .opacity(dragging == i ? 0.35 : 1)
                            .position(x:r.midX,y:r.midY)
                            .accessibilityAddTraits(.isButton)
                            .accessibilityLabel(key.label == " " ? "Space" : key.label)
                            .accessibilityAction { pick(i) }
                    }
                    if let i = dragging, keys.indices.contains(i) {
                        Text(label(keys[i])).font(.headline).padding(7).background(.indigo,in:RoundedRectangle(cornerRadius:7))
                            .position(x:position.x,y:max(12,position.y-(reduceMotion ? 0 : 20)))
                            .allowsHitTesting(false)
                    }
                }
                .frame(width:geo.size.width,height:geo.size.height,alignment:.topLeading)
                .contentShape(Rectangle())
                .highPriorityGesture(drag(keys,box:box))
            }
            actions
        }.padding(.horizontal,4)
    }
    private func drag(_ keys:[KeySpec],box:CGRect) -> some Gesture {
        func slot(_ point:CGPoint) -> Int? {
            keys.firstIndex { $0.rect(in:box).insetBy(dx:-2,dy:-1).contains(point) }
        }
        return DragGesture(minimumDistance:0,coordinateSpace:.local)
            .onChanged { value in
                guard let index = slot(value.startLocation) else { return }
                if hypot(value.translation.width,value.translation.height)>4 {
                    dragging = index
                    position = value.location
                    target = slot(value.location)
                }
            }
            .onEnded { value in
                defer { dragging = nil; target = nil }
                guard let source = slot(value.startLocation), let dest = slot(value.location) else { return }
                if source == dest { pick(source); return }
                var edit = current
                edit.order.swapAt(source,dest)
                save(edit)
                selected = nil
            }
    }
}
