import SwiftUI
import UIKit

struct SettingsPanel: View {
    @ObservedObject var profile: LocalProfile
    let transfer: Bool
    let apply: () -> Void
    @State private var notice = ""
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Picker("Height",selection:$profile.value.preset) {
                ForEach(HeightPreset.allCases) { p in Text(p.rawValue.capitalized).tag(p) }
            }.pickerStyle(.segmented)
            HStack {
                Text("\(Int(profile.value.preset.baseHeightPt + profile.value.fine)) pt")
                Slider(value:$profile.value.fine,in:-18...24,step:2)
            }
            Toggle("Liquid Glass",isOn:$profile.value.glass)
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
