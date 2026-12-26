import SwiftUI
import UIKit

enum KeyboardDrawerMode: Equatable {
    case tools,personal,gif
    case fix
    case settings
    case none
    case clipboard
    case emojiAndGif
    case translate
}

/// Offline native iOS Emoji catalog (Apple Color Emoji rendered natively by iOS, zero external assets).
enum EmojiCatalog {
    static let categories: [(name: String, icon: String, emojis: [String])] = [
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
    @State private var selectedEmojiTab: Int = 0
    @State private var showGifTab: Bool = false
    @State private var recent = UserDefaults.standard.stringArray(forKey:"recentEmoji") ?? []
    @State private var translateTarget: TranslateTargetLanguage = .hindi
    @State private var translateOutput = ""
    @State private var translateStatus = ""
    @State private var consent = false
    @State private var endpoint = ""
    @State private var working = false
    @State private var generation = UUID()
    private var categories: [(name:String, icon:String, emojis:[String])] {
        [("Recent","clock",recent)] + EmojiCatalog.categories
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
                            snippets = clipboard.loadSnippets()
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
                        Text("While visible and on return • text and images. May include private items.").font(.caption2)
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
                                snippets=clipboard.loadSnippets()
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
        .onReceive(NotificationCenter.default.publisher(for:.init("gbHistoryUpdated"))) { _ in snippets=clipboard.loadSnippets() }
        .environment(\.colorScheme,style.isLight ? .light : .dark)
        .onAppear { snippets = clipboard.loadSnippets(); if recent.isEmpty { selectedEmojiTab = 1 }; endpoint = translateService.gemini.relayEndpointURL?.absoluteString ?? "" }
        .onDisappear { generation = UUID(); translationTask?.cancel(); translateService.gemini.cancelInFlight() }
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
                                        onToast("Enable Full Access to copy images")
                                    }
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    if item.kind == .image, let uiImg = clipboard.thumbnail(item) {
                                        Image(uiImage: uiImg)
                                            .resizable()
                                            .scaledToFill()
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
                                                snippets = clipboard.loadSnippets()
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
                                        Button(name){clipboard.move(item.id,to:name);snippets=clipboard.loadSnippets()}
                                    }
                                }
                                Button(item.pinned ? "Unpin" : "Pin") { clipboard.togglePin(id:item.id); snippets = clipboard.loadSnippets() }
                                Button("Delete",role:.destructive) { clipboard.deleteItem(id:item.id); snippets = clipboard.loadSnippets() }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
        }
    }

    private var emojiBody: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                ForEach(categories.indices, id: \.self) { idx in
                    Button {
                        selectedEmojiTab = idx
                    } label: {
                        Image(systemName: categories[idx].icon)
                            .foregroundStyle(selectedEmojiTab == idx ? Color.primary : Color.gray)
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .background(selectedEmojiTab == idx ? Color.primary.opacity(0.15) : Color.clear)
                            .cornerRadius(8)
                    }
                }
            }
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: profile.value.options.emojiColumns), spacing: 6) {
                    ForEach(categories[selectedEmojiTab].emojis, id: \.self) { emoji in
                        Button {
                            onInsertText(emoji)
                            recent = Array(([emoji] + recent.filter { $0 != emoji }).prefix(24))
                            UserDefaults.standard.set(recent,forKey:"recentEmoji")
                        } label: {
                            Text(emoji).font(.system(size: 26))
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
        }
    }

    private var gifBody: some View {
        ScrollView {
            if hasFullAccess {
                GIFSearch()

                Button("Capture GIF from clipboard") {
                    guard UIPasteboard.general.contains(pasteboardTypes:["com.compuserve.gif"]),
                          clipboard.captureSystemPasteboardOnTap(hasFullAccess:true) != nil else { onToast("Copy a GIF first"); return }
                    snippets = clipboard.loadSnippets()
                }
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(snippets.filter { $0.imageFilename?.hasSuffix(".gif") == true }) { item in
                            if let thumb = clipboard.thumbnail(item) {
                                Button {
                                    if clipboard.copyImageToPasteboard(item,hasFullAccess:hasFullAccess) { onToast("GIF copied — tap Paste") }
                                } label: { Image(uiImage:thumb).resizable().scaledToFit().frame(height:55) }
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
    @State private var service=GeminiFixService(account:"giphy")
    @State private var query=""
    @State private var results=[GIFResult]()
    @State private var work:Task<Void,Never>?
    @State private var message=""
    func cancel(){work?.cancel();work=nil}
    var body:some View {
        VStack {
            DisclosureGroup("Powered by GIPHY • API setup") {
                Text("Paste your GIPHY API key to save in the keyboard Keychain. Overwrite the clipboard afterwards. Search sends only your displayed query to GIPHY. Never paste sensitive data.")
                PasteButton(payloadType:String.self){ values in
                    if let k=values.first,k.count>15,k.count<150,!k.contains(where:{$0.isWhitespace}) {
                        message=service.saveAPIKeyToKeychain(k) ? "Key saved" : "Keychain unavailable"
                    }
                }
                Button("Remove GIPHY key",role:.destructive){cancel();service.deleteAPIKeyFromKeychain();results=[];message=""}
            }
            HStack {
                PasteButton(payloadType:String.self){items in
                    cancel();results=[];query=""
                    if let value=items.first,value.count<=48,GeminiFixService.permitted(value){query=value}
                    else {message="Paste up to 48 non-sensitive characters, without numbers."}
                }
                Text(query.isEmpty ? "Paste search words" : query)
                if work != nil {Button("Cancel"){cancel()}}
                else {Button("Search GIPHY"){
                    work=Task { @MainActor in
                        do {
                            let found=try await service.searchGIF(query,access:true)
                            guard !Task.isCancelled else {return}
                            results=found;message=found.isEmpty ? "No matches" : "Tap to copy"
                        } catch {if !Task.isCancelled {message=serviceMessage(error)}}
                        if !Task.isCancelled {work=nil}
                    }
                }.disabled(query.isEmpty)}
            }
            Text(message)
            ScrollView(.horizontal) {
                HStack {
                    ForEach(results){item in
                        Button {
                            work=Task { @MainActor in
                                do {
                                    let data=try await service.gifBytes(item.images.fixed_width.url)
                                    guard !Task.isCancelled else {return}
                                    UIPasteboard.general.setData(data,forPasteboardType:"com.compuserve.gif")
                                    message="GIF copied — tap Paste"
                                } catch {if !Task.isCancelled {message=serviceMessage(error)}}
                                if !Task.isCancelled {work=nil}
                            }
                        } label: {
                            AsyncImage(url:item.images.fixed_width_small_still.url){image in image.resizable().scaledToFit()} placeholder:{Text(item.title).lineLimit(2)}
                                .frame(width:85,height:60).accessibilityLabel(item.title)
                        }.disabled(work != nil)
                    }
                }
            }
        }.onDisappear {cancel()}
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
