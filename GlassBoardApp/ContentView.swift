import SwiftUI

struct ContentView: View {
    @State private var selectedPreset: HeightPreset = .compact
    @State private var fineOffset: Double = 0
    @State private var glassEnabled: Bool = true
    @State private var autocorrectEnabled: Bool = AdaptiveLearningStore.shared.autocorrectEnabled
    @State private var swipeEnabled: Bool = AdaptiveLearningStore.shared.swipeEnabled
    @State private var learningEnabled: Bool = AdaptiveLearningStore.shared.learningEnabled

    @State private var playgroundText: String = ""
    @State private var newWord: String = ""
    @State private var editingWord: PersonalWordItem? = nil
    @State private var editWordDraft: String = ""
    @State private var personalWords: [PersonalWordItem] = AdaptiveLearningStore.shared.loadPersonalWords()

    @State private var newSnippet: String = ""
    @State private var clipboardItems: [ClipboardItem] = LocalClipboardStore().loadItems()

    // Optional Tenor GIF Key (OFF by default)
    @State private var tenorKeyInput: String = ""
    @State private var hasTenorKey: Bool = TenorGIFService().loadAPIKey() != nil

    // Optional Gemini (OFF by default)
    @State private var geminiEnabled: Bool = UserDefaults.standard.bool(forKey: "glassboard.gemini.enabled")
    @State private var disclosureAccepted: Bool = UserDefaults.standard.bool(forKey: "glassboard.gemini.disclosure")
    @State private var relayURLString: String = UserDefaults.standard.string(forKey: "glassboard.gemini.relay") ?? ""
    @State private var apiKeyInput: String = ""
    @State private var statusMessage: String = "Offline engine active. Network, GIF, and Gemini are OFF."

    private let learningStore = AdaptiveLearningStore.shared
    private let gemini = GeminiFixService()
    private let tenor = TenorGIFService()
    private let clipboard = LocalClipboardStore()

    var body: some View {
        NavigationStack {
            Form {
                Section("Setup & SideStore Status") {
                    Text("1. Install IPA in SideStore with Keep App Extensions enabled.")
                    Text("2. Settings → General → Keyboard → Keyboards → Add New Keyboard → GlassBoard.")
                    Text("3. Offline typing, swipe, emoji drawer, and en-IN/Hinglish autocorrect work with Allow Full Access OFF.")
                        .foregroundStyle(.secondary)
                    Text("4. Allow Full Access ON is only needed for system pasteboard text/image capture, Tenor GIF search, and manual Gemini Translate/AI Fix.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Layout & Liquid Glass") {
                    Picker("Height Preset", selection: $selectedPreset) {
                        ForEach(HeightPreset.allCases) { p in Text(p.title).tag(p) }
                    }
                    Slider(value: $fineOffset, in: -18...24, step: 2) {
                        Text("Fine Height Adjustment")
                    }
                    Text("Target portrait height: \(Int(selectedPreset.baseHeightPt + fineOffset)) pt (horizontal key centers locked)")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Liquid Glass Surface", isOn: $glassEnabled)
                }

                Section("Offline en-IN / Hinglish & Adaptive Learning") {
                    Toggle("Autocorrect", isOn: $autocorrectEnabled)
                        .onChange(of: autocorrectEnabled) { _, v in learningStore.autocorrectEnabled = v }
                    Toggle("Swipe Typing (SHARK2)", isOn: $swipeEnabled)
                        .onChange(of: swipeEnabled) { _, v in learningStore.swipeEnabled = v }
                    Toggle("On-Device Adaptive Learning", isOn: $learningEnabled)
                        .onChange(of: learningEnabled) { _, v in learningStore.learningEnabled = v }

                    HStack {
                        TextField("Add custom word (e.g. Balanagar)", text: $newWord)
                        Button("Pin") {
                            let w = newWord.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !w.isEmpty {
                                learningStore.saveOrUpdateWord(w, pinned: true)
                                personalWords = learningStore.loadPersonalWords()
                                newWord = ""
                            }
                        }
                    }

                    ForEach(personalWords) { item in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(item.word)
                                Text("Used \(item.count)x\(item.isPinned ? " • Pinned" : "")")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                learningStore.togglePin(word: item.word)
                                personalWords = learningStore.loadPersonalWords()
                            } label: {
                                Image(systemName: item.isPinned ? "pin.fill" : "pin")
                            }
                            .buttonStyle(.borderless)

                            Button("Edit") {
                                editingWord = item
                                editWordDraft = item.word
                            }
                            .font(.caption)
                            .buttonStyle(.borderless)
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            learningStore.deleteWord(personalWords[idx].word)
                        }
                        personalWords = learningStore.loadPersonalWords()
                    }

                    if !personalWords.isEmpty {
                        Button("Clear Learned & Custom Words", role: .destructive) {
                            learningStore.clearAll()
                            personalWords = []
                        }
                    }
                }

                Section("Local Saved Snippets (Works Full Access OFF)") {
                    HStack {
                        TextField("Save offline snippet...", text: $newSnippet)
                        Button("Save") {
                            clipboard.saveSnippet(newSnippet, pinned: true)
                            clipboardItems = clipboard.loadItems()
                            newSnippet = ""
                        }
                    }
                    ForEach(clipboardItems) { item in
                        HStack {
                            Text(item.kind == .image ? "[Image \(item.imageWidth ?? 0)×\(item.imageHeight ?? 0)]" : (item.text ?? ""))
                                .lineLimit(1)
                            Spacer()
                            if item.pinned {
                                Image(systemName: "pin.fill").font(.caption2).foregroundStyle(.cyan)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for idx in offsets {
                            clipboard.deleteItem(id: clipboardItems[idx].id)
                        }
                        clipboardItems = clipboard.loadItems()
                    }
                    Button("Clear All Clipboard Items", role: .destructive) {
                        clipboard.clearAll()
                        clipboardItems = []
                    }
                }

                Section("Typing Playground") {
                    TextField("Tap here to test GlassBoard...", text: $playgroundText, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Optional GIF Search (Tenor API v2 — OFF by Default)") {
                    SecureField("Paste Tenor API v2 Key (Keychain)", text: $tenorKeyInput)
                    HStack {
                        Button("Save Tenor Key") {
                            if tenor.saveAPIKey(tenorKeyInput) {
                                tenorKeyInput = ""
                                hasTenorKey = true
                                statusMessage = "Tenor API key saved to Keychain."
                            }
                        }
                        .disabled(tenorKeyInput.isEmpty)
                        Spacer()
                        Button("Remove Key", role: .destructive) {
                            tenor.deleteAPIKey()
                            hasTenorKey = false
                            statusMessage = "Tenor API key removed."
                        }
                        .disabled(!hasTenorKey)
                    }
                }

                Section("Optional Manual AI Fix & Translate (Gemini — OFF by Default)") {
                    Toggle("Enable Manual AI Fix & Translate", isOn: $geminiEnabled)
                        .onChange(of: geminiEnabled) { _, v in UserDefaults.standard.set(v, forKey: "glassboard.gemini.enabled") }
                    if geminiEnabled {
                        Text("Free-tier disclosure: Snippets you explicitly submit via AI Fix or Translate are sent to Google Gemini API (or your self-hosted relay) and may be subject to Google AI Studio free-tier terms. Never submit passwords or OTPs.")
                            .font(.caption).foregroundStyle(.orange)
                        Toggle("I understand the free-tier data disclosure", isOn: $disclosureAccepted)
                            .onChange(of: disclosureAccepted) { _, v in UserDefaults.standard.set(v, forKey: "glassboard.gemini.disclosure") }
                        TextField("Preferred: Self-hosted HTTPS Relay URL", text: $relayURLString)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onChange(of: relayURLString) { _, v in UserDefaults.standard.set(v, forKey: "glassboard.gemini.relay") }
                        SecureField("Or Opt-In BYOK Gemini API Key (Keychain)", text: $apiKeyInput)
                        HStack {
                            Button("Save Key") {
                                if gemini.saveAPIKeyToKeychain(apiKeyInput) {
                                    apiKeyInput = ""
                                    statusMessage = "Key saved to Keychain (device-only)."
                                }
                            }
                            Spacer()
                            Button("Clear / Revoke", role: .destructive) {
                                gemini.deleteAPIKeyFromKeychain()
                                statusMessage = "Key removed from Keychain. Revoke in Google AI Studio if needed."
                            }
                        }
                    }
                    Text(statusMessage).font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("GlassBoard")
            .alert("Edit Word", isPresented: Binding(
                get: { editingWord != nil },
                set: { if !$0 { editingWord = nil } }
            )) {
                TextField("Word", text: $editWordDraft)
                Button("Save") {
                    if let old = editingWord?.word {
                        learningStore.editWord(oldWord: old, newWord: editWordDraft)
                        personalWords = learningStore.loadPersonalWords()
                    }
                    editingWord = nil
                }
                Button("Cancel", role: .cancel) { editingWord = nil }
            }
        }
    }
}
