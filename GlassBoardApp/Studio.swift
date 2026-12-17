import SwiftUI
import UniformTypeIdentifiers

private struct PreviewKeys:UIViewRepresentable {
    let profile:Profile
    let page:KeyboardPage
    let theme:KeyboardTheme
    func makeUIView(context:Context)->KeyboardCanvasView { KeyboardCanvasView(spec:LayoutSpec.loadBundled()) }
    func updateUIView(_ view:KeyboardCanvasView,context:Context) {
        view.updateLayout(profile.layout(LayoutSpec.loadBundled()))
        view.page=page; view.theme=theme; view.options=profile.options
        view.glassStrength=profile.amount
        view.hapticStrength=0
    }
}
struct BoardPreview:View {
    @ObservedObject var profile:LocalProfile
    @State private var expanded=false
    @State private var page=KeyboardPage.letters
    @Environment(\.colorScheme) var scheme
    var body:some View {
        let p=profile.value
        let theme=p.options.theme(p.activeTheme,dark:scheme == .dark)
        let icons=p.options.tools.map(\.symbol)+["gearshape.fill","globe"]
        let symbols=p.options.leftMenu ? ["square.grid.2x2.fill"]+icons : icons+["square.grid.2x2.fill"]
        VStack {
            ZStack(alignment:.top) {
                GlassSurfaceBackdrop(theme:theme,strength:p.amount,finish:p.options.finish)
                PreviewKeys(profile:p,page:page,theme:theme)
                HStack {
                    ForEach(symbols,id:\.self) { icon in Image(systemName:icon).frame(maxWidth:.infinity) }
                }.foregroundStyle(Color(uiColor:theme.ink)).padding(.top,6)
            }.frame(height:(p.preset.baseHeightPt+p.fine)*(expanded ? 1 : 0.75))
                .clipShape(RoundedRectangle(cornerRadius:16)).allowsHitTesting(false)
            Picker("Page",selection:$page) {
                ForEach(KeyboardPage.allCases,id:\.self){ Text($0.rawValue.capitalized).tag($0) }
            }.pickerStyle(.segmented)
            Button(expanded ? "Collapse preview" : "Expand preview"){expanded.toggle()}
            Text("This preview uses the app profile. Copy profile here and import from the keyboard gear with Full Access, or adjust the gear directly offline.").font(.caption).foregroundStyle(.secondary)
        }
    }
}
struct StyleFile:FileDocument {
    static let readableContentTypes:[UTType]=[.plainText]
    var code:String
    init(_ p:Profile) {
        var safe=Profile()
        safe.preferences=p.options;safe.mine=p.mine;safe.customKeys=p.customKeys
        safe.fine=p.fine;safe.preset=p.preset;safe.theme=p.theme;safe.glassStrength=p.glassStrength
        safe.glass=p.glass;safe.correct=p.correct;safe.learn=p.learn;safe.swipe=p.swipe
        safe.hapticStrength=p.hapticStrength
        code="GB3-"+((try? JSONEncoder().encode(safe)) ?? Data()).base64EncodedString()
    }
    init(configuration:ReadConfiguration) throws {
        guard let bytes=configuration.file.regularFileContents,bytes.count<200000 else { throw CocoaError(.fileReadCorruptFile) }
        code=String(decoding:bytes,as:UTF8.self)
    }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:Data(code.utf8)) }
}
struct Backup:View {
    @ObservedObject var profile:LocalProfile
    @State private var exporting=false
    @State private var importing=false
    @State private var message=""
    var body:some View {
        Text("Save to Files or iCloud Drive manually. Excludes personal words, shortcuts, statistics, clipboard and credentials.").font(.caption)
        Button("Export settings"){exporting=true}
            .fileExporter(isPresented:$exporting,document:StyleFile(profile.value),contentType:.plainText,defaultFilename:"GlassBoard") { result in
                message=(try? result.get())==nil ? "Export cancelled" : "Saved"
            }
        Button("Restore settings"){importing=true}
            .fileImporter(isPresented:$importing,allowedContentTypes:[.plainText]) { result in
                message="Could not read settings"
                guard let url=try? result.get() else {return}
                let access=url.startAccessingSecurityScopedResource()
                defer {if access {url.stopAccessingSecurityScopedResource()} }
                guard let size=try? url.resourceValues(forKeys:[.fileSizeKey]).fileSize,size<200000,
                      let code=try? String(contentsOf:url,encoding:.utf8) else {return}
                let old=profile.value
                guard profile.restore(code) else {return}
                var restored=profile.value
                restored.pairs=old.pairs;restored.words=old.words;restored.pins=old.pins
                restored.rejected=old.rejected;restored.approvedFixes=old.approvedFixes;restored.shortcuts=old.shortcuts
                profile.value=restored
                message="App settings restored"
            }
        Text(message).font(.caption)
    }
}
struct HelpLinks:View {
    var body:some View {
        Section("GlassBoard • Redline") {
            DisclosureGroup("What’s new") { Text("Glass finishes, tap calibration, custom toolbar, phrase shortcuts and manual AI styles.") }
            DisclosureGroup("Guide and tips") {
                Text("Add GlassBoard in Settings → General → Keyboard → Keyboards. Hold the globe to switch. Hold Space to move the cursor. Open the grid for tools. Use the system mic for dictation. Secure fields and some apps require Apple’s keyboard.")
            }
            DisclosureGroup("Privacy") {
                Text("Keyboard learning and optional counters stay local. The keyboard gear shows its own tap data. Profile transfer uses the system pasteboard. AI requests require your action. Use the provider’s console to revoke keys.")
            }
            DisclosureGroup("Licenses and credits") {
                Text("System typography and SF Symbols by Apple. User-supplied 76,827-entry word list with reported SCOWL and Hunspell origins. Redistribution rights unverified. Offline word sequences derived from seven public-domain texts via GITenberg. See ATTRIBUTION.md in the source archive.")
            }
            Text("Version "+(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")+" • build "+(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""))
        }
        Section("Support • choose a recipient") {
            ForEach(["Report a bug","Suggest a feature","Suggest a language","Contact developer"],id:\.self) { title in
                ShareLink(item:"GlassBoard — "+title+"\n",subject:Text(title)){Text(title)}
            }
        }
    }
}
