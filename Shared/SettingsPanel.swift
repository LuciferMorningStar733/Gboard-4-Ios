import SwiftUI
import UIKit

struct SettingsPanel: View {
    @ObservedObject var profile: LocalProfile
    let transfer: Bool
    let apply: () -> Void
    var openEditor:(() -> Void)? = nil
    @State private var editing = false
    @State private var notice = ""
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Button {
                if let openEditor { openEditor() } else { editing.toggle() }
            } label: {
                Label("Customize keys",systemImage:"rectangle.3.group")
            }.buttonStyle(.borderedProminent)
            if editing {
                KeyEditor(profile:profile,done:{ editing = false }).frame(height:265)
            }
            Picker("Height",selection:Binding(get:{ profile.value.preset },set:{ choice in
                var value = profile.value
                value.preset = choice
                value.fine = 0
                profile.value = value
            })) {
                ForEach(HeightPreset.allCases) { p in Text(p.rawValue.capitalized).tag(p) }
            }.pickerStyle(.segmented)
            HStack {
                let height = Binding<Double>(get:{
                    min(344,max(224,Double(profile.value.preset.baseHeightPt)+profile.value.fine))
                },set:{ value in
                    profile.value.fine = value-Double(profile.value.preset.baseHeightPt)
                })
                Text("\(Int(height.wrappedValue)) pt").monospacedDigit().font(.caption)
                Slider(value:height,in:224...344,step:1).accessibilityLabel("Portrait height")
                Stepper("Height",value:height,in:224...344,step:1).labelsHidden()
            }
            Toggle("Liquid Glass",isOn:$profile.value.glass)
            HStack {
                let strength = Binding<Double>(get:{ profile.value.hapticStrength ?? 0.6 },
                                               set:{ profile.value.hapticStrength = $0 })
                Text("Haptics")
                Slider(value:strength,in:0...1,step:0.1).accessibilityLabel("Key haptics")
                Text(strength.wrappedValue == 0 ? "Off" : "\(Int((100*strength.wrappedValue).rounded()))%")
                    .font(.caption).monospacedDigit()
            }
            Toggle("Autocorrect",isOn:$profile.value.correct)
            Toggle("Swipe",isOn:$profile.value.swipe)
            Toggle("Learn words and word pairs locally",isOn:$profile.value.learn)
            Text("Profiles stay separate. To edit keyboard words in the app, copy here, import in the app, edit, then copy and import back. This replaces the receiving profile. Copies include learned words and pairs.").font(.caption)
            if transfer {
                HStack {
                    Button("Copy profile") {
                        UIPasteboard.general.setItems([["public.utf8-plain-text":profile.encoded()]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(120)])
                        notice = "Local copy expires in two minutes."
                    }
                    Button("Import profile") {
                        notice = profile.restore(UIPasteboard.general.string ?? "") ? "Profile imported." : "No valid profile."
                    }
                }.buttonStyle(.bordered)
            } else { Text("Profile transfer requires Full Access.").font(.caption) }
            Text(notice).font(.caption)
            Button("Clear personal words and history",role:.destructive) { profile.value.clear() }.buttonStyle(.bordered)
        }.onChange(of:profile.value) { _,_ in apply() }
    }
}
