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
        ("Smileys", "face.smiling", ["😂","🤣","😭","💀","🔥","❤️","😍","😊","🙏","🫡","😎","🤔","😅","🥲","😤","😡","🤯","🥳","😴","🤝","👍","👎","👏","🙌","💯","✨","⚡","🚀","🫶","👀","🤡","🫠","😬","🙄","😌","🤩"]),
        ("Savage & Memes", "flame.fill", ["💀","☠️","🤡","🔥","💯","🧢","🐐","🗿","🫡","🤨","💅","😮‍💨","😤","😈","👹","🤖","👾","🎯","🏆","🥇","💸","📈","📉","🧠","⚡","💥","💣","🚨","🚩","✅","❌"]),
        ("Tech & Dev", "laptopcomputer", ["💻","📱","⌨️","🖥️","🖱️","🔋","🔌","📡","🛠️","⚙️","🔧","🧪","🧬","📦","📁","🔒","🔓","🔑","🌐","☁️","🚀","🐛","🧩","📊","⏱️","💾","💿"]),
        ("India & Food", "fork.knife", ["🇮🇳","🙏","🪔","🏏","🛺","🛵","🏍️","☕","🍵","🍛","🍲","🍗","🍕","🍔","🍟","🌮","🍩","🍫","🍺","🥂","🎉","🎊","🎶","🎬"])
    ]
}

/// Unified Liquid Glass drawer host for Clipboard (Text + Images), Emoji/GIF, and Translate.
struct KeyboardDrawerView: View {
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

    init(mode:KeyboardDrawerMode,selectTool:@escaping(BoardTool)->Void,hasFullAccess:Bool,clipboard:LocalClipboardStore,profile:LocalProfile,
         opening:CursorStamp?,applyFix:@escaping (GeminiFixPreview,Bool)->Bool,
         testHaptic:@escaping () -> Void, applySettings:@escaping () -> Void, readyToInsert:@escaping () -> Bool,
         translateService:TranslateService,onInsertText:@escaping (String) -> Void,
         onToast:@escaping (String) -> Void,onClose:@escaping () -> Void) {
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
                            onToast(hasFullAccess ? "Clipboard empty" : "Enable Full Access for system clipboard")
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
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3)) {
                        ForEach(BoardTool.allCases,id:\.self) { tool in
                            Button { selectTool(tool) } label: {
                                VStack { Image(systemName:tool.symbol); Text(tool.rawValue).font(.caption) }.frame(maxWidth:.infinity)
                            }.buttonStyle(.bordered)
                        }
                    }.padding(.horizontal)
                }
            case .personal:
                ScrollView { PersonalTools(profile:profile,access:hasFullAccess,insert:onInsertText).padding() }
            case .gif: gifBody
            case .fix:
                InlineFix(access:hasFullAccess,stamp:opening,current:readyToInsert,apply:applyFix,close:onClose)
            case .settings:
                ScrollView { SettingsPanel(profile:profile,transfer:hasFullAccess,apply:applySettings,openEditor:{ editingKeys = true },testHaptic:testHaptic).padding() }
            case .clipboard:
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
        .background(Color(uiColor:profile.value.activeTheme.base))
        .environment(\.colorScheme,profile.value.activeTheme.isLight ? .light : .dark)
        .onAppear { snippets = clipboard.loadSnippets(); if recent.isEmpty { selectedEmojiTab = 1 }; endpoint = translateService.gemini.relayEndpointURL?.absoluteString ?? "" }
        .onDisappear { generation = UUID(); translateService.gemini.cancelInFlight() }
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
                    Text("Tap Capture to grab text or an image from iOS Clipboard (Full Access), or save snippets in GlassBoard app.")
                        .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(snippets) { item in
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
                                        Text(item.kind == .image ? "IMG" : "TXT")
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                .padding(8)
                                .background(Color.primary.opacity(0.08))
                                .cornerRadius(10)
                            }.contextMenu {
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
        VStack {
            Text("Tenor search has closed. Copy a GIF in another app, then use Paste.")
            if hasFullAccess {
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
        }.font(.caption).padding()
    }

    private var translateBody: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:8) {
                if !hasFullAccess { Text("Inline translation requires Full Access. Manual translation is also available in GlassBoard.") }
                else {
                    Text("Copy a short, non-sensitive line in your app, then tap Load. Do not send passwords or private information. Google may use free-tier inputs and outputs to improve products. Human reviewers may read them.").font(.caption)
                    Button("Load text from clipboard") {
                        consent = false
                        translateOutput = ""
                        translateStatus = UIPasteboard.general.string ?? ""
                        if !GeminiFixService.permitted(translateStatus) { translateStatus = ""; onToast("Use 1–280 characters without numbers or secrets") }
                    }.disabled(working)
                    Text(translateStatus).foregroundStyle(Color.primary)
                    Picker("Language",selection:$translateTarget) {
                        ForEach(TranslateTargetLanguage.allCases) { lang in Text(lang.rawValue).tag(lang) }
                    }.disabled(working).onChange(of:translateTarget) { _,_ in translateOutput = "" }
                    Toggle("I agree to send the displayed text",isOn:$consent)
                    Button("Load private relay from local transfer") {
                        guard let code = UIPasteboard.general.string,
                              let config = RelayConfig.decode(code) else { onToast("Copy relay setup from GlassBoard first"); return }
                        translateService.gemini.relayEndpointURL = config.url
                        translateService.gemini.relayToken = config.token
                        endpoint = config.url.absoluteString
                        onToast("Loaded for this session")
                    }.disabled(working)
                    Text(endpoint.isEmpty ? "Use the keyboard Gemini key saved in AI edits, or import your relay." : endpoint).font(.caption)
                    Button(working ? "Translating…" : "Send for translation") {
                        let service = translateService
                        service.gemini.isEnabled = true
                        service.gemini.freeTierDisclosureAccepted = consent
                        let ticket = generation
                        working = true
                        translateOutput = ""
                        Task { @MainActor in
                            defer { working = false }
                            do {
                                let result = try await service.translate(text:translateStatus,target:translateTarget,hasFullAccess:hasFullAccess)
                                guard generation == ticket, consent, readyToInsert() else { onToast("Cursor changed. Reopen Translate."); return }
                                translateOutput = result
                            } catch { onToast(serviceMessage(error)) }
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
            }.padding(.horizontal)
        }
    }
}
