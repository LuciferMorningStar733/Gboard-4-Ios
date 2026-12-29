import SwiftUI
import UIKit
import ImageIO

enum KeyboardDrawerMode: Equatable {
    case tools,personal,gif
    case fix
    case settings
    case none
    case clipboard
    case emojiAndGif
    case translate
}

// Only the drawer that displays saved history may load it. GIF surfaces
// retain GIF metadata only, not independent private clipboard text or stills.
enum DrawerHistoryScope:Equatable {
    case none, clipboard, gifs

    static func resolve(mode:KeyboardDrawerMode,showGIFTab:Bool,hasFullAccess:Bool)->Self {
        if mode == .clipboard {return .clipboard}
        if hasFullAccess && (mode == .gif || (mode == .emojiAndGif && showGIFTab)) {return .gifs}
        return .none
    }

    func read(_ load:()->[ClipboardSnippet])->[ClipboardSnippet] {
        switch self {
        case .none:return []
        case .clipboard:return load()
        case .gifs:return load().filter(\.isGIF)
        }
    }
}

/// Offline native iOS Emoji catalog (Apple Color Emoji rendered natively by iOS, zero external assets).
enum EmojiCatalog {
    static let quickCategories: [(name: String, icon: String, emojis: [String])] = [
        ("Smileys", "face.smiling", ["😂","🤣","😭","💀","🔥","❤️","😍","😊","🙏","🫡","😎","🤔","😅","🥲","😤","😡","🤯","🥳","😴","🤝","👍","👎","👏","🙌","💯","✨","⚡","🚀","🫶","👀","🤡","🫠","😬","🙄","😌","🤩","🙂"]),
        ("Savage & Memes", "flame.fill", ["💀","☠️","🤡","🔥","💯","🧢","🐐","🗿","🫡","🤨","💅","😮‍💨","😤","😈","👹","🤖","👾","🎯","🏆","🥇","💸","📈","📉","🧠","⚡","💥","💣","🚨","🚩","✅","❌"]),
        ("Tech & Dev", "laptopcomputer", ["💻","📱","⌨️","🖥️","🖱️","🔋","🔌","📡","🛠️","⚙️","🔧","🧪","🧬","📦","📁","🔒","🔓","🔑","🌐","☁️","🚀","🐛","🧩","📊","⏱️","💾","💿"]),
        ("India & Food", "fork.knife", ["🇮🇳","🙏","🪔","🏏","🛺","🛵","🏍️","☕","🍵","🍛","🍲","🍗","🍕","🍔","🍟","🌮","🍩","🍫","🍺","🥂","🎉","🎊","🎶","🎬"])
    ]
}

/// Unified Liquid Glass drawer host for Clipboard (Text + Images), Emoji/GIF, and Translate.
struct KeyboardDrawerView: View {
    let settings:()->Void
    let selectTool:(BoardTool)->Void
    let mode: KeyboardDrawerMode
    let hasFullAccess: Bool
    let clipboard: LocalClipboardStore
    @ObservedObject var profile: LocalProfile
    let opening:CursorStamp?
    let applyFix:(GeminiFixPreview,Bool)->Bool
    let testHaptic: () -> Void
    let applySettings: () -> Void
    let readyToInsert: () -> Bool
    let translateService: TranslateService
    let onInsertText: (String) -> Void
    let onToast: (String) -> Void
    let onClose: () -> Void

    @AppStorage("captureVisible") private var autoSave=false
    let live:(TranslateTargetLanguage)->Void
    init(live:@escaping(TranslateTargetLanguage)->Void,mode:KeyboardDrawerMode,settings:@escaping()->Void,selectTool:@escaping(BoardTool)->Void,hasFullAccess:Bool,clipboard:LocalClipboardStore,profile:LocalProfile,
         opening:CursorStamp?,applyFix:@escaping (GeminiFixPreview,Bool)->Bool,
         testHaptic:@escaping () -> Void, applySettings:@escaping () -> Void, readyToInsert:@escaping () -> Bool,
         translateService:TranslateService,onInsertText:@escaping (String) -> Void,
         onToast:@escaping (String) -> Void,onClose:@escaping () -> Void) {
        self.live=live
        self.settings=settings
        self.selectTool=selectTool
        self.mode = mode
        self.hasFullAccess = hasFullAccess
        self.clipboard = clipboard
        self.profile = profile
        self.opening = opening
        self.applyFix = applyFix
        self.testHaptic = testHaptic
        self.applySettings = applySettings
        self.readyToInsert = readyToInsert
        self.translateService = translateService
        self.onInsertText = onInsertText
        self.onToast = onToast
        self.onClose = onClose
    }

    @State private var editingKeys = false
    @State private var folder="All"
    @State private var searchClips=""
    @State private var searching=false
    @State private var snippets: [ClipboardSnippet] = []
    @State private var historyVisible=false
    private var historyScope:DrawerHistoryScope {
        .resolve(mode:mode,showGIFTab:showGifTab,hasFullAccess:hasFullAccess)
    }
    private func refreshHistory() {
        guard historyVisible else {snippets=[];return}
        snippets=historyScope.read{clipboard.loadSnippets()}
    }
    @State private var selectedEmojiTab: Int = 0
    @State private var showGifTab: Bool = false
    @State private var recent = UserDefaults.standard.stringArray(forKey:"recentEmoji") ?? []
    @State private var emojiQuery=""
    @State private var emojiSearching=false
    @State private var emojiLibrary:UnicodeEmojiLibrary?
    @State private var emojiSearchWorker=EmojiSearchWorker()
    @State private var emojiSearchSnapshot:EmojiSearchSnapshot?
    private var emojiSearchRequest:EmojiSearchRequest? {
        guard mode == .emojiAndGif,!showGifTab,!emojiQuery.isEmpty,
              let library=emojiLibrary else{return nil}
        return EmojiSearchRequest(query:emojiQuery,library:library)
    }
    // The view never exposes an older query's results while the current
    // query is waiting, even before its new task begins.
    private var currentEmojiSearch:EmojiSearchSnapshot? {
        guard let snapshot=emojiSearchSnapshot,snapshot.matches(emojiSearchRequest) else{return nil}
        return snapshot
    }
    @State private var savedGIFPinnedOnly=false
    @State private var emojiCounts = UserDefaults.standard.dictionary(forKey:"emojiCounts") as? [String:Int] ?? [:]
    private var frequent:[String] {
        Array(emojiCounts.keys.sorted{
            let a=emojiCounts[$0] ?? 0, b=emojiCounts[$1] ?? 0
            return a==b ? $0<$1 : a>b
        }.prefix(48))
    }
    @State private var translateTarget: TranslateTargetLanguage = .hindi
    @State private var translateOutput = ""
    @State private var translateStatus = ""
    @State private var consent = false
    @State private var endpoint = ""
    @State private var working = false
    @State private var generation = UUID()
    private var categories: [(name:String, icon:String, emojis:[String])] {
        [("Recent","clock",recent),("Frequent","star.fill",frequent)] + EmojiCatalog.quickCategories + (emojiLibrary?.categories ?? [])
    }

    @Environment(\.colorScheme) private var scheme
    private var style:KeyboardTheme {profile.value.options.theme(profile.value.activeTheme,dark:scheme == .dark)}
    var body: some View {
        VStack(spacing: 6) {
            if editingKeys {
                KeyEditor(profile:profile,done:{ editingKeys = false })
                    .onChange(of:profile.value.customKeys) { _,_ in applySettings() }
            } else {
            HStack {
                Text(drawerTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                Spacer()
                if mode == .clipboard {
                    Button("Capture") {
                        if let item = clipboard.captureSystemPasteboardOnTap(hasFullAccess: hasFullAccess) {
                            refreshHistory()
                            onToast(item.kind == .image ? "Captured image from clipboard" : "Captured text")
                        } else {
                            onToast(hasFullAccess ? "Empty, sensitive or unavailable" : "Enable Full Access for system clipboard")
                        }
                    }
                    .font(.caption.weight(.medium))
                    .buttonStyle(.bordered)

                    Button("Clear") {
                        clipboard.clearAll()
                        snippets = []
                    }
                    .font(.caption)
                    .foregroundStyle(.red)
                } else if mode == .emojiAndGif {
                    Picker("", selection: $showGifTab) {
                        Text("Emoji").tag(false)
                        Text("GIF").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 130)
                }
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.primary.opacity(0.8))
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 6)

            switch mode {
            case .tools:
                ScrollView {
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:7),count:3),spacing:7) {
                        ForEach(BoardTool.allCases,id:\.self) { tool in
                            Button { selectTool(tool) } label: {
                                VStack(spacing:5) {
                                    Image(systemName:tool.symbol).font(.system(size:18,weight:.medium))
                                        .foregroundStyle(tool == .ai ? Color.indigo : Color.primary)
                                    Text(tool.rawValue).font(.caption.weight(.medium)).lineLimit(1)
                                }.frame(maxWidth:.infinity,minHeight:56)
                                .background(.thinMaterial,in:RoundedRectangle(cornerRadius:15))
                                .overlay(RoundedRectangle(cornerRadius:15).stroke(.white.opacity(0.22),lineWidth:0.6))
                            }.buttonStyle(.plain)
                        }
                        Button(action:settings){Label("Settings",systemImage:"gearshape").font(.caption.weight(.medium))}
                    }.padding(.horizontal,9)
                }
            case .personal:
                ScrollView { PersonalTools(profile:profile,access:hasFullAccess,insert:onInsertText).padding() }
            case .gif: gifBody
            case .fix:
                if hasFullAccess {
                    Button {selectTool(.write)} label: {
                        Label("Write a message",systemImage:"square.and.pencil").font(.subheadline.bold())
                    }
                }
                InlineFix(access:hasFullAccess,stamp:opening,current:readyToInsert,apply:applyFix,close:onClose)
            case .settings:
                ScrollView { SettingsPanel(profile:profile,transfer:hasFullAccess,apply:applySettings,openEditor:{ editingKeys = true },testHaptic:testHaptic).padding() }
            case .clipboard:
                if searching {
                    ClipQuery(text:$searchClips)
                } else if hasFullAccess {
                    Toggle(isOn:$autoSave) {
                        Text("Save new copies").font(.subheadline.bold())
                        Text("While visible and on return • text and still images. GIFs are manual. May include private items.").font(.caption2)
                    }.padding(.horizontal,12).onChange(of:autoSave){_,on in
                        if on {UserDefaults.standard.set(UIPasteboard.general.changeCount,forKey:"lastSeenCopy")}
                    }
                }
                HStack {
                    Menu(folder){
                        ForEach(["All","Pinned"]+LocalClipboardStore.folders,id:\.self){ name in Button(name){folder=name} }
                    }
                    Spacer()
                    Button(searchClips.isEmpty ? "Search" : String(searchClips.prefix(10))) {searching.toggle()}
                    if !searchClips.isEmpty {Button("Clear search"){searchClips="";searching=false}}
                    Spacer()
                    Menu("Expiry"){
                        ForEach([1,6,24,72,168],id:\.self){h in
                            Button((clipboard.hours==h ? "✓ " : "")+"Unpinned • \(h) h"){
                                clipboard.hours=h
                                refreshHistory()
                            }
                        }
                    }
                }.font(.caption.bold()).padding(.horizontal)
                clipboardBody
            case .emojiAndGif:
                if showGifTab { gifBody } else { emojiBody }
            case .translate:
                translateBody
            case .none:
                EmptyView()
            }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial,in:RoundedRectangle(cornerRadius:20))
        .padding(.horizontal,4)
        .onReceive(NotificationCenter.default.publisher(for:.init("gbHistoryUpdated"))) { _ in
            if historyVisible,historyScope != .none {refreshHistory()}
        }
        .onChange(of:historyScope) { _,_ in refreshHistory() }
        .environment(\.colorScheme,style.isLight ? .light : .dark)
        .onAppear {
            historyVisible=true
            refreshHistory()
            if mode == .emojiAndGif,recent.isEmpty {selectedEmojiTab=2}
            if mode == .translate {endpoint=translateService.gemini.relayEndpointURL?.absoluteString ?? ""}
        }
        .task(id: mode == .emojiAndGif && !showGifTab) {
            guard mode == .emojiAndGif && !showGifTab else {emojiLibrary=nil;return}
            if emojiLibrary == nil {
                let load=Task.detached(priority:.userInitiated){
                    UnicodeEmojiLibrary.loadForDrawer(shouldCancel:{Task.isCancelled})
                }
                let snapshot=await withTaskCancellationHandler(operation:{await load.value},onCancel:{load.cancel()})
                guard !Task.isCancelled,let snapshot else{return}
                emojiLibrary=snapshot
            }
        }
        .task(id:emojiSearchRequest) {
            guard !Task.isCancelled else{return}
            guard let request=emojiSearchRequest,let library=emojiLibrary else {
                emojiSearchSnapshot=nil;return
            }
            if emojiSearchSnapshot?.matches(request)==true {return}
            emojiSearchSnapshot=nil
            // Rapid query edits cancel this delay before any worker call.
            do {try await Task.sleep(nanoseconds:40_000_000)}catch{return}
            guard !Task.isCancelled,emojiSearchRequest==request else{return}
            let result=await emojiSearchWorker.search(request,in:library)
            guard !Task.isCancelled,emojiSearchRequest==request,
                  let result,result.matches(request) else{return}
            emojiSearchSnapshot=result
        }
        .onDisappear {
            historyVisible=false
            snippets=[]
            emojiSearchSnapshot=nil;emojiLibrary=nil;generation = UUID()
            translationTask?.cancel();translateService.gemini.cancelInFlight()
        }
    }

    private var drawerTitle: String {
        switch mode {
        case .tools: return "Tools"
        case .personal: return "Shortcuts and my info"
        case .gif: return "GIFs"
        case .fix: return "AI Fix"
        case .settings: return "Keyboard settings"
        case .clipboard: return "Clipboard"
        case .emojiAndGif: return showGifTab ? "GIFs" : "iOS Emojis"
        case .translate: return "Translate"
        case .none: return ""
        }
    }

    private var clipboardBody: some View {
        Group {
            if snippets.isEmpty {
                VStack(spacing: 6) {
                    Text("No saved clipboard items yet.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Copy text or an image, then tap Capture. For screenshots, use Copy in the screenshot preview.")
                        .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(snippets.filter{LocalClipboardStore.matches($0,folder,searchClips)}) { item in
                            Button {
                                if item.kind == .text, let t = item.text {
                                    onInsertText(t)
                                } else if item.kind == .image {
                                    if clipboard.copyImageToPasteboard(item, hasFullAccess: hasFullAccess) {
                                        onToast("Image copied — tap Paste in app")
                                    } else {
                                        onToast(hasFullAccess ? "Image unavailable or keyboard memory is low" : "Enable Full Access to copy images")
                                    }
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    if item.kind == .image {
                                        LocalMediaPreviewTile(item:item,store:clipboard,fill:true)
                                            .frame(height: 58)
                                            .clipped()
                                            .cornerRadius(6)
                                    } else {
                                        Text(item.text ?? "")
                                            .font(.caption)
                                            .foregroundStyle(Color.primary)
                                            .lineLimit(3)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    HStack {
                                        Image(systemName: item.pinned ? "pin.fill" : "pin")
                                            .font(.caption2)
                                            .foregroundStyle(item.pinned ? Color.yellow : Color.gray)
                                            .onTapGesture {
                                                clipboard.togglePin(id: item.id)
                                                refreshHistory()
                                            }
                                        Spacer()
                                        Text(item.folder ?? "Inbox")
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                .padding(8)
                                .background(Color.primary.opacity(0.08))
                                .cornerRadius(10)
                            }.contextMenu {
                                Menu("Move to") {
                                    ForEach(LocalClipboardStore.folders,id:\.self){name in
                                        Button(name){clipboard.move(item.id,to:name);refreshHistory()}
                                    }
                                }
                                Button(item.pinned ? "Unpin" : "Pin") { clipboard.togglePin(id:item.id); refreshHistory() }
                                Button("Delete",role:.destructive) { clipboard.deleteItem(id:item.id); refreshHistory() }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
        }
    }

    private func pickEmoji(_ emoji:String) {
        onInsertText(emoji)
        recent=Array(([emoji]+recent.filter{$0 != emoji}).prefix(48))
        UserDefaults.standard.set(recent,forKey:"recentEmoji")
        emojiCounts[emoji]=min(255,(emojiCounts[emoji] ?? 0)+1)
        if emojiCounts.count>128 {
            let victims=emojiCounts.keys.filter{$0 != emoji}.sorted{
                let a=emojiCounts[$0] ?? 0,b=emojiCounts[$1] ?? 0
                return a==b ? $0<$1 : a<b
            }
            for victim in victims.prefix(emojiCounts.count-128) {emojiCounts.removeValue(forKey:victim)}
        }
        UserDefaults.standard.set(emojiCounts,forKey:"emojiCounts")
    }

    @ViewBuilder private func emojiTile(_ emoji:String)->some View {
        let variants=emojiLibrary?.variants(for:emoji) ?? []
        let label=Text(emoji).font(.system(size:26)).frame(minHeight:32)
        if variants.isEmpty {
            Button{pickEmoji(emoji)}label:{label}
                .accessibilityLabel((emojiLibrary?.name(for:emoji) ?? emoji))
        } else {
            Button{pickEmoji(emoji)}label:{
                label.overlay(alignment:.bottomTrailing){
                    Image(systemName:"chevron.down").font(.system(size:6)).foregroundStyle(.secondary)
                }
            }.accessibilityLabel((emojiLibrary?.name(for:emoji) ?? emoji)+", hold for skin tones")
            .contextMenu{
                ForEach(variants,id:\.self){variant in
                    Button(variant+" "+(emojiLibrary?.name(for:variant) ?? variant)){pickEmoji(variant)}
                }
            }
        }
    }

    private var emojiBody: some View {
        VStack(spacing:5) {
            HStack(spacing:8) {
                Button {
                    emojiSearching.toggle()
                } label: {
                    Label(emojiQuery.isEmpty ? "Search emoji" : emojiQuery,systemImage:"magnifyingglass")
                        .font(.caption).lineLimit(1)
                }.accessibilityLabel("Search emoji")
                Spacer()
                if hasFullAccess {
                    PasteButton(payloadType:String.self){values in
                        if let value=values.first,value.utf8.count<=256 {
                            emojiQuery=String(value.prefix(64));emojiSearching=false
                        }
                    }.accessibilityLabel("Paste offline emoji query")
                }
                if !emojiQuery.isEmpty {
                    Button("Clear"){emojiQuery=""}.font(.caption)
                }
                if emojiSearching {Button("Done"){emojiSearching=false}.font(.caption)}
            }.padding(.horizontal,8)
            if emojiSearching { ClipQuery(text:$emojiQuery) }
            if emojiLibrary == nil {Text("Loading full offline emoji catalogue…").font(.caption2).foregroundStyle(.secondary)}
            if emojiQuery.isEmpty {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:5) {
                        ForEach(categories.indices,id:\.self){idx in
                            Button{selectedEmojiTab=idx}label:{
                                Image(systemName:categories[idx].icon)
                                    .foregroundStyle(selectedEmojiTab==idx ? Color.primary : Color.secondary)
                                    .padding(.vertical,4).padding(.horizontal,8)
                                    .background(selectedEmojiTab==idx ? Color.primary.opacity(0.15) : Color.clear)
                                    .cornerRadius(8)
                            }.accessibilityLabel(categories[idx].name)
                        }
                    }.padding(.horizontal,5)
                }
                if categories.indices.contains(selectedEmojiTab) {
                    Text(categories[selectedEmojiTab].name).font(.caption2).foregroundStyle(.secondary)
                }
            }
            let shown=emojiQuery.isEmpty ?
                (categories.indices.contains(selectedEmojiTab) ? categories[selectedEmojiTab].emojis : []) :
                (currentEmojiSearch?.results ?? [])
            if shown.isEmpty {
                Text(emojiQuery.isEmpty ? "Choose an emoji to add it here." :
                     (emojiLibrary==nil ? "Loading search index…" : (currentEmojiSearch==nil ? "Searching…" : "No matching emoji")))
                    .font(.caption).foregroundStyle(.secondary)
                Spacer(minLength:0)
            } else {
                ScrollView {
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:4),count:profile.value.options.emojiColumns),spacing:4) {
                        ForEach(shown,id:\.self){emoji in emojiTile(emoji)}
                    }.padding(.horizontal,8)
                }.id(emojiQuery.isEmpty ? "category-\(selectedEmojiTab)" : "search")
            }
        }
    }

    private var gifBody: some View {
        ScrollView {
            if hasFullAccess {
                GIFSearch(access:hasFullAccess)

                HStack {
                    Text("Saved local GIFs").font(.caption.bold())
                    Spacer()
                    Button(savedGIFPinnedOnly ? "Show all" : "Pinned only"){savedGIFPinnedOnly.toggle()}
                        .accessibilityLabel(savedGIFPinnedOnly ? "Show all saved GIFs" : "Show pinned GIFs")
                }
                Text("Capture only GIFs you own or are authorised to store. Hold a saved tile to pin or remove it.").font(.caption2).foregroundStyle(.secondary)
                Button("Capture GIF from clipboard") {
                    guard clipboard.captureGIFOnTap(hasFullAccess:hasFullAccess) != nil else {
                        onToast("No usable GIF, or keyboard memory is low"); return
                    }
                    refreshHistory()
                    savedGIFPinnedOnly=false
                }
                ScrollView(.horizontal) {
                    LazyHStack {
                        ForEach(snippets.filter { $0.isGIF && (!savedGIFPinnedOnly || $0.pinned) }) { item in
                            Button {
                                if clipboard.copyImageToPasteboard(item,hasFullAccess:hasFullAccess) {onToast("GIF copied — tap Paste")}
                                else {onToast("Saved GIF unavailable or keyboard memory is low")}
                            } label: {
                                LocalMediaPreviewTile(item:item,store:clipboard)
                                    .frame(width:80,height:55)
                                    .overlay(alignment:.topTrailing){if item.pinned {Image(systemName:"pin.fill").padding(3)}}
                                    .accessibilityLabel(item.pinned ? "Copy pinned GIF" : "Copy saved GIF")
                            }.contextMenu {
                                Button(item.pinned ? "Unpin GIF" : "Pin GIF") {
                                    clipboard.togglePin(id:item.id);refreshHistory()
                                }
                                Button("Remove saved GIF",role:.destructive) {
                                    clipboard.deleteItem(id:item.id);refreshHistory()
                                }
                            }
                        }
                    }
                }
            } else { Text("Local GIF capture requires Full Access.") }
        }.font(.caption).padding(.horizontal)
    }

    @State private var useDeepL=false
    @State private var deepL=GeminiFixService(account:"deepl")
    @State private var translationTask:Task<Void,Never>?
    @ViewBuilder private var manualTranslation:some View {
        Toggle("Use DeepL instead of Gemini",isOn:$useDeepL).disabled(working).onChange(of:useDeepL){ _,_ in translateOutput="";consent=false }
        if useDeepL {
            Text("Paste a DeepL key into the keyboard Keychain. Clear your clipboard afterwards. Sends the displayed text to DeepL. Availability varies by language. Use Gemini for Hinglish.").font(.caption)
            PasteButton(payloadType:String.self){ values in
                if let key=values.first,key.count>15,key.count<160,!key.contains(where:{$0.isWhitespace}) {onToast(deepL.saveAPIKeyToKeychain(key) ? "DeepL key saved" : "Keychain unavailable")}
            }
            Button("Remove DeepL key"){deepL.deleteAPIKeyFromKeychain()}
        }
        Button("Load text from clipboard") {
            consent = false
            translateOutput = ""
            translateStatus = UIPasteboard.general.string ?? ""
            if !GeminiFixService.permitted(translateStatus) { translateStatus = ""; onToast("Use 1–280 characters without numbers or secrets") }
        }.disabled(working)
        Text(translateStatus).foregroundStyle(Color.primary)
        Toggle("I agree to send the displayed text",isOn:$consent)
        if !useDeepL {
        Button("Load private relay from local transfer") {
            guard let code = UIPasteboard.general.string,
                  let config = RelayConfig.decode(code) else { onToast("Copy relay setup from GlassBoard first"); return }
            translateService.gemini.relayEndpointURL = config.url
            translateService.gemini.relayToken = config.token
            endpoint = config.url.absoluteString
            onToast("Loaded for this session")
        }.disabled(working)
        Text(endpoint.isEmpty ? "Use the keyboard Gemini key saved in AI edits, or import your relay." : endpoint).font(.caption)
        }
        if working { Button("Cancel"){translationTask?.cancel();translateService.gemini.cancelInFlight(); generation=UUID(); working=false} }
        Button(working ? "Translating…" : "Send for translation") {
            let service = translateService
            service.gemini.isEnabled = true
            service.gemini.freeTierDisclosureAccepted = consent
            let ticket = generation
            working = true
            translateOutput = ""
            translationTask=Task { @MainActor in
                defer { if generation==ticket { working = false } }
                do {
                    let result:String
                    if useDeepL { result=try await deepL.deepL(translateStatus,to:translateTarget,consent:consent,access:hasFullAccess) }
                    else { result=try await service.translate(text:translateStatus,target:translateTarget,hasFullAccess:hasFullAccess) }
                    guard !Task.isCancelled else {return}
                    guard generation == ticket, consent, readyToInsert() else { onToast("Cursor changed. Reopen Translate."); return }
                    translateOutput = result
                } catch { if !Task.isCancelled {onToast(serviceMessage(error))} }
            }
        }.disabled(working || !consent || translateStatus.isEmpty || !readyToInsert() )
        if !translateOutput.isEmpty {
            Text(translateOutput)
            Button("Insert") {
                guard readyToInsert() else { onToast("Cursor changed"); return }
                onInsertText(translateOutput)
                onClose()
            }
        }
    }

    private var translateBody: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:8) {
                if !hasFullAccess { Text("Inline translation requires Full Access. Manual translation is also available in Synapse.") }
                else {
                    HStack {
                        Label("Auto",systemImage:"globe").font(.subheadline)
                        Image(systemName:"arrow.right").foregroundStyle(.secondary)
                        Picker("To",selection:$translateTarget){
                            ForEach(TranslateTargetLanguage.allCases){Text($0.rawValue).tag($0)}
                        }.labelsHidden().disabled(working).onChange(of:translateTarget){_,_ in translateOutput=""}
                        Spacer()
                    }
                    Text("Live sends only your Translate draft after each pause. Google may train on free-tier requests and human reviewers may read them. Avoid private text.").font(.caption)
                    if translateService.gemini.loadAPIKeyFromKeychain() != nil {
                        Button {live(translateTarget)} label:{
                            Label("Start live · Gemini",systemImage:"waveform").frame(maxWidth:.infinity)
                        }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).disabled(working)
                    } else {Button("Connect Gemini"){selectTool(.ai)}}
                    DisclosureGroup("Paste, DeepL or private relay") {
                        manualTranslation
                    }
                }
            }.padding(.horizontal)
        }
    }
}

private struct GIFSearch:View {
    let access:Bool
    @State private var service=GeminiFixService(account:"giphy")
    @State private var query=""
    @State private var activeQuery=""
    @State private var queryEditing=false
    @State private var results=[GIFResult]()
    @State private var pageOffset=0
    @State private var nextOffset:Int?
    @State private var work:Task<Void,Never>?
    @State private var message=""
    @State private var generation=UUID()
    private static let categories=["Reactions","Laugh","Love","Celebration","Sad","Sports","Memes","Animals","Work","Thank you","Good morning"]
    private func cancel(){generation=UUID();work?.cancel();work=nil}
    private func submit(_ value:String,offset:Int=0){
        guard access,!value.isEmpty,(0...GIFSearchPage.maxOffset).contains(offset) else{return}
        cancel();results=[];nextOffset=nil;pageOffset=offset;activeQuery=value;query=value;queryEditing=false;message="Searching…"
        let ticket=generation
        work=Task { @MainActor in
            defer {if generation==ticket {work=nil}}
            guard !Task.isCancelled,generation==ticket else{return}
            guard let reservation=GIFMediaValidation.reserveOnline(8*1024*1024) else {
                message="Keyboard memory is low. Try again after previews finish.";return
            }
            defer {GIFMediaValidation.releaseOnline(reservation)}
            do {
                let page=try await service.searchGIFPage(value,offset:offset,access:access,reservation:reservation)
                guard !Task.isCancelled,generation==ticket else{return}
                results=page.items;pageOffset=page.offset;nextOffset=page.nextOffset
                message=page.items.isEmpty ? "No usable results on this page" : "Tap a result to copy the GIF"
            } catch {if !Task.isCancelled,generation==ticket {message=serviceMessage(error)}}
        }
    }
    private func copy(_ item:GIFResult){
        guard access,work==nil else{return}
        message="Copying GIF…"
        let ticket=generation
        work=Task { @MainActor in
            defer {if generation==ticket {work=nil}}
            guard !Task.isCancelled,generation==ticket else{return}
            guard let reservation=GIFMediaValidation.reserveOnline(12*1024*1024) else {
                message="Keyboard memory is low. Try again after previews finish.";return
            }
            defer {GIFMediaValidation.releaseOnline(reservation)}
            do {
                let data=try await service.gifBytes(item.gifURL,access:access)
                guard !Task.isCancelled,generation==ticket else{return}
                guard GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024) else {message="Keyboard memory is low. Reopen to copy a GIF.";return}
                UIPasteboard.general.setData(data,forPasteboardType:"com.compuserve.gif")
                message="GIF copied — tap Paste in the host app"
            }catch{if !Task.isCancelled,generation==ticket {message=serviceMessage(error)}}
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:5) {
            HStack {
                Image("PoweredByGIPHY").resizable().scaledToFit().frame(width:100,height:24)
                    .accessibilityLabel("Powered By GIPHY")
                Spacer()
                Text("Online results").font(.caption2).foregroundStyle(.secondary)
            }
            DisclosureGroup("GIPHY API setup") {
                Text("Online browsing uses your own GIPHY API key, saved in the keyboard Keychain. Provider limits apply. Only the query displayed here is sent, never the host text. Each page is requested only when you tap. GIFs up to 4 MB are supported, within image and frame limits. Offline captures work without this key.")
                PasteButton(payloadType:String.self){ values in
                    if let k=values.first,k.count>15,k.count<150,!k.contains(where:{$0.isWhitespace}) {
                        message=service.saveAPIKeyToKeychain(k) ? "Key saved. Clear the clipboard afterwards." : "Keychain unavailable"
                    }
                }
                Button("Remove GIPHY key",role:.destructive){cancel();service.deleteAPIKeyFromKeychain();results=[];activeQuery="";pageOffset=0;nextOffset=nil;message=""}
            }
            ScrollView(.horizontal,showsIndicators:false){
                HStack(spacing:6){ForEach(Self.categories,id:\.self){category in
                    Button(category){submit(category)}.buttonStyle(.bordered).accessibilityLabel("Browse "+category+" GIFs")
                }}
            }
            HStack(spacing:5){
                Button {queryEditing.toggle()} label:{Label(query.isEmpty ? "Type search" : query,systemImage:"magnifyingglass").lineLimit(1)}
                    .accessibilityLabel("Type GIF query")
                Spacer(minLength:2)
                if queryEditing {Button("Done"){queryEditing=false}}
                PasteButton(payloadType:String.self){items in
                    cancel();results=[];activeQuery="";query="";pageOffset=0;nextOffset=nil
                    if let value=items.first,value.count<=48,GeminiFixService.permitted(value){query=value;message=""}
                    else {message="Paste up to 48 non-sensitive characters, without numbers."}
                }.accessibilityLabel("Paste GIF query")
                if work != nil {Button("Cancel"){cancel();message="Cancelled"}}
                else {Button("Search"){submit(query)}.disabled(query.isEmpty)}
            }
            if queryEditing {ClipQuery(text:$query)}
            if !query.isEmpty {Button("Clear query"){cancel();query="";activeQuery="";results=[];pageOffset=0;nextOffset=nil;message=""}}
            if !message.isEmpty {Text(message).accessibilityIdentifier("synapse.gif.status")}
            if !activeQuery.isEmpty,query==activeQuery,(pageOffset>0 || nextOffset != nil) {
                HStack {
                    Button("Previous"){submit(activeQuery,offset:max(0,pageOffset-GIFSearchPage.pageSize))}
                        .disabled(work != nil || pageOffset==0)
                    Spacer()
                    Text("Page \(pageOffset/GIFSearchPage.pageSize+1)").monospacedDigit()
                    Spacer()
                    Button("Next"){if let offset=nextOffset {submit(activeQuery,offset:offset)}}
                        .disabled(work != nil || nextOffset==nil)
                }.font(.caption)
            }
            ScrollView(.horizontal,showsIndicators:false){
                LazyHStack(spacing:6){
                    ForEach(results){item in
                        Button{copy(item)} label:{
                            GIFPreviewTile(url:item.previewURL,title:item.title,service:service,access:access)
                                .frame(width:85,height:60).accessibilityLabel(item.title)
                        }.disabled(work != nil)
                    }
                }
            }
        }.onChange(of:query){_,newValue in
            if newValue != activeQuery {cancel();results=[];pageOffset=0;nextOffset=nil;message=""}
        }.onChange(of:access){_,enabled in if !enabled {cancel();results=[];pageOffset=0;nextOffset=nil;message=""}}
        .onDisappear{cancel();results=[];pageOffset=0;nextOffset=nil}
    }
}

/// Only a small still preview is decoded, with no shared URL cache. The
/// visible tile owns the downsampled image and drops it when dismissed.
private struct GIFPreviewTile:View {
    let url:URL?
    let title:String
    let service:GeminiFixService
    let access:Bool
    @State private var thumbnail:UIImage?
    var body:some View {
        Group {
            if let thumbnail {Image(uiImage:thumbnail).resizable().scaledToFit()}
            else {Text(title).font(.caption2).lineLimit(2).multilineTextAlignment(.center)}
        }.task(id:url){
            guard access,thumbnail==nil,let url,!Task.isCancelled,
                  let reservation=await GIFMediaValidation.reservePreview() else{return}
            defer {GIFMediaValidation.releaseOnline(reservation)}
            guard !Task.isCancelled else{return}
            do {
                let data=try await service.gifThumbnailBytes(url,access:access)
                guard !Task.isCancelled,GIFMediaValidation.canContinueOnline(reservation,bytes:8*1024*1024),
                      let source=GIFMediaValidation.previewSource(data),
                      let image=CGImageSourceCreateThumbnailAtIndex(source,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:128,kCGImageSourceShouldCacheImmediately:true] as CFDictionary) else{return}
                thumbnail=UIImage(cgImage:image)
            } catch { /* Accessible title remains available without preview. */ }
        }.onDisappear{thumbnail=nil}
    }
}

private struct ClipQuery:View {
    @Binding var text:String
    var body:some View {
        VStack(spacing:2) {
            ForEach(["qwertyuiop","asdfghjkl","zxcvbnm ⌫"],id:\.self){row in
                HStack(spacing:3) {
                    ForEach(Array(row),id:\.self){letter in
                        Button {
                            if letter=="⌫" {text=String(text.dropLast())}
                            else if text.count<40 {text.append(letter)}
                        } label:{Text(letter==" " ? "␣" : String(letter)).frame(maxWidth:.infinity,minHeight:24).background(.thinMaterial,in:RoundedRectangle(cornerRadius:5))}
                    }
                }
            }
        }.padding(.horizontal,4)
    }
}
