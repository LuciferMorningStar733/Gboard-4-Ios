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
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        code="GB3-"+((try? encoder.encode(safe)) ?? Data()).base64EncodedString()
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
        LinkedSettings(profile:profile,monitor:false)
    }
}
struct HelpLinks:View {
    var body:some View {
        Section("GlassBoard • Redline") {
            DisclosureGroup("What’s new") { Text("Match a screenshot under Keyboard. Try drag-to-delete, flick symbols, cursor speed and Quiet toolbar from the gear. Open the number pad and tap ƒ for calculations. Hold a clipboard item to move it.") }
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
        Section("Community links") {
            CommunityLink(title:"Discord",host:"discord.gg")
            CommunityLink(title:"Reddit",host:"reddit.com")
        }
        Section("Support • choose a recipient") {
            ForEach(["Report a bug","Suggest a feature","Suggest a language","Contact developer"],id:\.self) { title in
                ShareLink(item:"GlassBoard — "+title+"\n",subject:Text(title)){Text(title)}
            }
        }
    }
}

struct CommunityLink:View {
    let title:String
    let host:String
    @State private var address=""
    var body:some View {
        DisclosureGroup(title) {
            TextField("Your community URL",text:$address).keyboardType(.URL).autocorrectionDisabled().textInputAutocapitalization(.never)
            if let url=URL(string:address),url.scheme=="https",url.host==host || url.host=="www."+host {
                Link("Open "+title,destination:url)
                Button("Save link"){UserDefaults.standard.set(address,forKey:"community."+host)}
            }
            Button("Remove link"){address="";UserDefaults.standard.removeObject(forKey:"community."+host)}
        }.onAppear{address=UserDefaults.standard.string(forKey:"community."+host) ?? ""}
    }
}

// The user selects their own exported settings file via Files. No CloudKit container.
struct LinkedSettings:View {
    @ObservedObject var profile:LocalProfile
    var monitor=true
    @AppStorage("studio.bookmark") private var bookmark=Data()
    @AppStorage("studio.last") private var last=""
    @Environment(\.scenePhase) private var phase
    @State private var choosing=false
    @AppStorage("studio.message") private var notice=""
    @AppStorage("studio.conflict") private var conflict=false
    private var code:String {
        var safe=profile.value
        safe.approvedFixes=nil;safe.shortcuts=nil;safe.pairs=[:];safe.words=[:];safe.rejected=[:];safe.pins=[]
        return StyleFile(safe).code
    }
    private func link(_ url:URL) throws {
        let scope=url.startAccessingSecurityScopedResource()
        defer {if scope {url.stopAccessingSecurityScopedResource()}}
        guard try read(url)==code else {notice="Choose an unchanged export of this profile.";return}
        bookmark=try url.bookmarkData(options:.minimalBookmark,includingResourceValuesForKeys:nil,relativeTo:nil)
        last=code;notice="Linked. Settings update while the app is active.";conflict=false
    }
    private func read(_ url:URL) throws -> String {
        guard let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize,size<200000 else {throw CocoaError(.fileReadCorruptFile)}
        return try String(contentsOf:url,encoding:.utf8)
    }
    private func reconcile(acceptFile:Bool=false) {
        guard !bookmark.isEmpty else {return}
        do {
            var stale=false
            let url=try URL(resolvingBookmarkData:bookmark,options:[],relativeTo:nil,bookmarkDataIsStale:&stale)
            let scope=url.startAccessingSecurityScopedResource()
            defer {if scope {url.stopAccessingSecurityScopedResource()}}
            guard !stale else {notice="Relink the file in Files.";return}
            let remote=try read(url)
            let local=code
            if remote != last && remote != local {
                if local != last && !acceptFile {conflict=true;notice="Both copies changed. Unlink to keep local settings or load the file.";return}
                let old=profile.value
                guard profile.restore(remote) else {notice="Invalid profile";return}
                var clean=profile.value
                clean.pairs=old.pairs;clean.words=old.words;clean.pins=old.pins
                clean.rejected=old.rejected;clean.approvedFixes=old.approvedFixes;clean.shortcuts=old.shortcuts
                profile.value=clean
            } else if local != remote {
                try local.write(to:url,atomically:true,encoding:.utf8)
            }
            last=code;notice="Settings up to date";conflict=false
        } catch { notice="File unavailable. Check Files or relink." }
    }
    var body:some View {
        if monitor {
            Color.clear.frame(width:0,height:0)
                .onAppear{reconcile()}
                .onChange(of:phase){_,value in if value == .active {reconcile()} }
                .task(id:code) {
                    guard !bookmark.isEmpty else {return}
                    try? await Task.sleep(for:.milliseconds(650))
                    if !Task.isCancelled {reconcile()}
                }
        } else {
        Text("Optional Files sync").font(.headline)
        if bookmark.isEmpty {
            Text("Export your app settings to iCloud Drive, then link that file. While this app is open it saves changes and loads file updates on return. Your keyboard still needs manual transfer.").font(.caption)
            Button("Link my exported settings file"){choosing=true}
                .fileImporter(isPresented:$choosing,allowedContentTypes:[.plainText]) { result in
                    do {try link(result.get())} catch {notice="Unable to link file"}
                }
        } else {
            Button("Sync now"){reconcile()}
            if conflict {Button("Use file settings"){reconcile(acceptFile:true)}}
            Button("Unlink file",role:.destructive){bookmark=Data();last="";notice="";conflict=false}
        }
        Text(notice).font(.caption)
            .onAppear{reconcile()}
        }
    }
}
