import SwiftUI
import UIKit

struct SettingsPanel: View {
    @ObservedObject var profile: LocalProfile
    let transfer: Bool
    let apply: () -> Void
    var openEditor:(() -> Void)? = nil
    var testHaptic:(() -> Void)? = nil
    @State private var editing = false
    @State private var notice = ""
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            if openEditor != nil {
                ForEach(ControlGroup.allCases) { group in
                    DisclosureGroup(group.rawValue) {
                        Controls(profile:profile,group:group)
                        if group == .data && Bundle.main.bundleURL.pathExtension == "appex" { FlightRecorderReportView(canCopy:transfer) }
                        if transfer && group == .data {
                            Button("Copy counts and tap map for 60 seconds") {
                                UIPasteboard.general.setItems([["public.utf8-plain-text":Metrics.shared.value.export]],options:[.localOnly:true,.expirationDate:Date().addingTimeInterval(60)])
                                notice="Statistics copied locally"
                            }.buttonStyle(.bordered)
                        }
                    }
                }
            }
            if profile.value.geometry != nil {
                Button("Reset screenshot geometry"){ profile.value.geometry=nil;profile.value.customKeys?["letters"]=nil;profile.value.preset = .compact;profile.value.fine=0 }
            }
            AppearanceSettings(profile:profile)
            HStack {
                let strength = Binding<Double>(get:{ profile.value.hapticStrength ?? 0.6 },
                                               set:{ profile.value.hapticStrength = $0 })
                Text("Haptics")
                if let testHaptic {
                    Button("Test",action:testHaptic).buttonStyle(.bordered).disabled(strength.wrappedValue == 0)
                }
                Slider(value:strength,in:0...1,step:0.1).accessibilityLabel("Key haptics")
                Text(strength.wrappedValue == 0 ? "Off" : "\(Int((100*strength.wrappedValue).rounded()))%")
                    .font(.caption).monospacedDigit()
            }
            Button {
                if profile.value.options.setup != .mine { profile.value.choose(.mine) }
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
            Toggle("Autocorrect",isOn:$profile.value.correct)
            Toggle("Swipe",isOn:$profile.value.swipe)
            Toggle("Learn words and word pairs locally",isOn:$profile.value.learn)
            Text("Profiles stay separate. To edit keyboard words in the app, copy here, import in the app, edit, then copy and import back. This replaces the receiving profile. Copies include learned words, pairs and shortcuts.").font(.caption)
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
            if let fixes = profile.value.approvedFixes, !fixes.isEmpty {
                DisclosureGroup("Approved word fixes") {
                    ForEach(fixes.keys.sorted(),id:\.self) { word in
                        HStack {
                            Text(word + " → " + (fixes[word] ?? ""))
                            Spacer()
                            Button("Forget",role:.destructive) { profile.value.approvedFixes?[word] = nil }
                        }.buttonStyle(.borderless)
                    }
                }
            }
            Button("Clear personal words and history",role:.destructive) { profile.value.clear() }.buttonStyle(.bordered)
        }.onChange(of:profile.value) { _,_ in apply() }
    }
}

private struct AppearanceSettings: View {
    @ObservedObject var profile:LocalProfile
    @Environment(\.accessibilityReduceTransparency) var reduced
    @Environment(\.colorSchemeContrast) var contrast
    @Environment(\.colorScheme) var scheme

    var body: some View {
        let theme = profile.value.options.theme(profile.value.activeTheme,dark:scheme == .dark)
        let amount = profile.value.amount
        let colors = KeycapPalette.resolved(theme:theme,strength:amount)
        VStack(alignment:.leading,spacing:6) {
            Picker("Theme",selection:Binding(get:{ profile.value.activeTheme },set:{ option in
                var next = profile.value
                next.theme = option
                next.glass = option.isGlass
                profile.value = next
            })) {
                ForEach(KeyboardTheme.allCases,id:\.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }.pickerStyle(.menu)
            Picker("Key shape",selection:Binding(get:{profile.value.options.shapeStyle},set:{profile.value.options.shapeStyle=$0})) {
                ForEach(KeyShapeStyle.allCases) { style in Text(style.title).tag(style) }
            }.pickerStyle(.menu)
            Text("Shapes change the visible keycaps, not tap or swipe targets. Circle and Soft Square keep wide control keys full width.")
                .font(.caption).foregroundStyle(.secondary)
            Group {
                if #available(iOS 26.0,*),profile.value.options.shapeStyle == .classic,
                   theme.isGlass,amount>0,!reduced,contrast != .increased,
                   profile.value.options.finish != .drawn,profile.value.options.allowsGlass(ProcessInfo.processInfo.thermalState) {
                    GlassEffectContainer(spacing:0) {
                        HStack(spacing:5) {
                            ForEach(["Q","W","E","R","T","↵"],id:\.self) { label in
                                Text(label).font(.system(size:18,weight:.medium))
                                    .foregroundStyle(Color(uiColor:theme.ink))
                                    .frame(maxWidth:.infinity,minHeight:33)
                                    .background(Color(uiColor:label=="↵" ? colors.actionFill : colors.regularFill).opacity(1-amount))
                                    .glassEffect(profile.value.options.finish == .clear ? .clear : .regular,
                                                 in:.rect(cornerRadius:profile.value.options.radius))
                            }
                        }
                    }
                    .environment(\.colorScheme,theme.isLight ? .light : .dark)
                } else {
            HStack(spacing:5) {
                ForEach(["Q","W","E","R","T","↵"],id:\.self) { label in
                    let shape=KeycapPreviewShape(style:profile.value.options.shapeStyle,radius:CGFloat(profile.value.options.radius),
                                                 kind:label == "↵" ? "action" : "char")
                    Text(label).font(.system(size:18,weight:.medium))
                        .foregroundStyle(Color(uiColor:colors.labelColor))
                        .frame(maxWidth:.infinity,minHeight:33)
                        .background(Color(uiColor:label == "↵" ? colors.actionFill : colors.regularFill),in:shape)
                        .overlay(shape.stroke(Color(uiColor:colors.rimHighlight),lineWidth:0.75))
                }
            }
                }
            }
            .padding(7)
            .background(GlassSurfaceBackdrop(theme:theme,strength:amount,finish:profile.value.options.finish))
            .clipShape(RoundedRectangle(cornerRadius:12))
            .accessibilityHidden(true)
            if theme.isGlass {
                HStack {
                    Text("Glass")
                    Slider(value:Binding(get:{ profile.value.amount },set:{ profile.value.glassStrength = $0 }),
                           in:0...1,step:0.01).accessibilityLabel("Glass effect")
                    Text("\(Int((amount*100).rounded()))%").monospacedDigit().font(.caption)
                }.disabled(reduced || contrast == .increased)
                if reduced || contrast == .increased {
                    Text("Accessibility settings keep the keyboard opaque.").font(.caption)
                }
            }
        }
    }
}
