import SwiftUI
import LiquidBoardCore

struct ContentView: View {
    @State private var sizeConfig = AppGroupStorage.loadSizeConfig(from: AppGroupStorage.resolvedDefaults())
    @State private var geminiConfig = AppGroupStorage.loadGeminiConfig(from: AppGroupStorage.resolvedDefaults())
    @State private var autocorrectEnabled = AppGroupStorage.resolvedDefaults().object(forKey: "liquidboard.autocorrectEnabled") as? Bool ?? true
    @State private var learningEnabled = AppGroupStorage.resolvedDefaults().object(forKey: "liquidboard.learningEnabled") as? Bool ?? true
    @State private var swipeEnabled = AppGroupStorage.resolvedDefaults().object(forKey: "liquidboard.swipeEnabled") as? Bool ?? true

    @State private var playgroundText = ""
    @State private var searchPlaygroundText = ""
    @State private var newWordText = ""
    @State private var newSnippetText = ""
    @State private var benchmarkSummary = "Tap Run Benchmark to measure offline en-IN & Hinglish accuracy."

    @State private var apiKeyInput = ""
    @State private var hasStoredKey = KeychainStore().loadAPIKey() != nil
    @State private var availableModels: [String] = []
    @State private var geminiStatus = ""
    @State private var aiTestInput = "teh meeting in ameerpet is tomorow"
    @State private var aiTestOutput = ""

    private let defaults = AppGroupStorage.resolvedDefaults()
    private let dictionary = DictionaryStore(defaults: AppGroupStorage.resolvedDefaults())
    private let clipboard = ClipboardStore(defaults: AppGroupStorage.resolvedDefaults())
    private let geminiService = GeminiService()

    var body: some View {
        TabView {
            setupTab
                .tabItem { Label("Setup", systemImage: "keyboard") }
            layoutTab
                .tabItem { Label("Layout", systemImage: "slider.horizontal.3") }
            playgroundTab
                .tabItem { Label("Playground", systemImage: "text.cursor") }
            dictionaryTab
                .tabItem { Label("Dictionary", systemImage: "book.closed") }
            aiFixTab
                .tabItem { Label("AI & Privacy", systemImage: "sparkles") }
        }
    }

    private var setupTab: some View {
        NavigationStack {
            List {
                Section("SideStore & iOS Activation") {
                    Label("1. Import LiquidBoard.ipa in SideStore and choose Keep Extensions if prompted.", systemImage: "1.circle")
                    Label("2. Open iOS Settings → General → Keyboard → Keyboards → Add New Keyboard.", systemImage: "2.circle")
                    Label("3. Select LiquidBoard. Leave Allow Full Access OFF for pure offline typing.", systemImage: "3.circle")
                    Label("4. Refresh in SideStore before 7-day Personal Team expiry.", systemImage: "4.circle")
                }
                Section("Offline vs Full Access") {
                    Text("Works with Full Access OFF: All 3 layouts (Letters, Symbols, Number Pad), Liquid Glass, offline en-IN + Hinglish autocorrect, swipe typing, one-action undo, personal dictionary.")
                        .font(.footnote)
                    Text("iOS OS Limitations: Password/secure fields, certain phone-number fields, and apps that explicitly disable third-party keyboards always fall back to the system keyboard. System dictation is triggered from the iOS bottom chin.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("LiquidBoard")
        }
    }

    private var layoutTab: some View {
        NavigationStack {
            Form {
                Section("Height Preset (Low-Profile Default)") {
                    Picker("Preset", selection: $sizeConfig.preset) {
                        ForEach(HeightPreset.allCases, id: \.self) { p in
                            Text(p.displayName).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: sizeConfig.preset) { _, _ in saveLayout() }

                    VStack(alignment: .leading) {
                        Text("Fine Height: \(Int(sizeConfig.fineHeightOffset)) pt")
                        Slider(value: $sizeConfig.fineHeightOffset, in: -24...28, step: 2)
                            .onChange(of: sizeConfig.fineHeightOffset) { _, _ in saveLayout() }
                    }
                    Toggle("Liquid Glass Surface", isOn: $sizeConfig.glassEnabled)
                        .onChange(of: sizeConfig.glassEnabled) { _, _ in saveLayout() }
                }

                Section("Typing Engine") {
                    Toggle("Offline Autocorrect", isOn: $autocorrectEnabled)
                        .onChange(of: autocorrectEnabled) { _, v in defaults.set(v, forKey: "liquidboard.autocorrectEnabled") }
                    Toggle("Swipe Typing", isOn: $swipeEnabled)
                        .onChange(of: swipeEnabled) { _, v in defaults.set(v, forKey: "liquidboard.swipeEnabled") }
                    Toggle("Local Learning (Accept/Reject)", isOn: $learningEnabled)
                        .onChange(of: learningEnabled) { _, v in defaults.set(v, forKey: "liquidboard.learningEnabled") }
                }
            }
            .navigationTitle("Layout & Typing")
        }
    }

    private var playgroundTab: some View {
        NavigationStack {
            Form {
                Section("Ordinary Text Field") {
                    TextField("Type here with LiquidBoard...", text: $playgroundText, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section("Search Field (Tests Magnifier Context Key)") {
                    TextField("Search query...", text: $searchPlaygroundText)
                        .submitLabel(.search)
                }
                Section("Local Saved Snippets") {
                    HStack {
                        TextField("Add offline snippet...", text: $newSnippetText)
                        Button("Save") {
                            clipboard.addSnippet(newSnippetText, pinned: true)
                            newSnippetText = ""
                        }
                    }
                    Button("Clear All Snippets", role: .destructive) {
                        clipboard.clearAll()
                    }
                }
            }
            .navigationTitle("Playground")
        }
    }

    private var dictionaryTab: some View {
        NavigationStack {
            Form {
                Section("Custom & Pinned Words") {
                    HStack {
                        TextField("Add word (e.g. Madhapur)", text: $newWordText)
                        Button("Pin") {
                            dictionary.addOrPinWord(newWordText, pin: true)
                            newWordText = ""
                        }
                    }
                    Button("Clear Personal Dictionary", role: .destructive) {
                        dictionary.clearPersonalDictionary()
                    }
                }
                Section("Offline Autocorrect Benchmark") {
                    Text(benchmarkSummary)
                        .font(.footnote)
                    Button("Run Held-Out Benchmark") {
                        let engine = OfflineAutocorrectEngine(dictionary: dictionary)
                        let r = BenchmarkSuite.run(engine: engine)
                        benchmarkSummary = String(
                            format: "Top-1: %.1f%% (Baseline %.1f%%) | Top-3: %.1f%% | Auto-Precision: %.1f%% | Coverage: %.1f%% | Protected False: %d | Avg: %.2f ms",
                            r.top1Rate * 100, r.baselineTop1Rate * 100, r.top3Recall * 100,
                            r.autoPrecision * 100, r.autoCoverage * 100,
                            r.protectedFalseCorrections, r.averageSuggestLatencyMs
                        )
                    }
                }
            }
            .navigationTitle("Dictionary")
        }
    }

    private var aiFixTab: some View {
        NavigationStack {
            Form {
                Section("Privacy & Disclosure (Off by Default)") {
                    Text(GeminiService.freeTierDisclosureText)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Toggle("I understand and accept free-tier disclosure", isOn: $geminiConfig.hasAcceptedDisclosure)
                        .onChange(of: geminiConfig.hasAcceptedDisclosure) { _, _ in saveGemini() }
                    Toggle("Enable Manual AI Fix", isOn: $geminiConfig.isEnabled)
                        .disabled(!geminiConfig.hasAcceptedDisclosure)
                        .onChange(of: geminiConfig.isEnabled) { _, _ in saveGemini() }
                }

                Section("Option A: Self-Hosted HTTPS Relay (Recommended)") {
                    TextField("https://your-relay.example/fix", text: Binding(
                        get: { geminiConfig.relayEndpointURL ?? "" },
                        set: { geminiConfig.relayEndpointURL = $0.isEmpty ? nil : $0; saveGemini() }
                    ))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                }

                Section("Option B: Direct BYOK (Private Build Keychain)") {
                    SecureField("Paste Gemini API Key (stored in Keychain)", text: $apiKeyInput)
                    HStack {
                        Button("Save Key") {
                            if KeychainStore().saveAPIKey(apiKeyInput) {
                                hasStoredKey = true
                                apiKeyInput = ""
                                geminiStatus = "Key saved to Keychain."
                            }
                        }
                        .disabled(apiKeyInput.isEmpty)

                        Spacer()

                        Button("Remove Key", role: .destructive) {
                            _ = KeychainStore().deleteAPIKey()
                            hasStoredKey = false
                            availableModels = []
                            geminiConfig.selectedModel = ""
                            saveGemini()
                            geminiStatus = "Key removed. Revoke in Google AI Studio if needed."
                        }
                        .disabled(!hasStoredKey)
                    }

                    Button("Verify Available Models") {
                        guard let key = KeychainStore().loadAPIKey() else {
                            geminiStatus = "No key in Keychain."
                            return
                        }
                        geminiStatus = "Querying /v1beta/models..."
                        geminiService.fetchAvailableModels(apiKey: key) { res in
                            DispatchQueue.main.async {
                                switch res {
                                case .success(let models):
                                    availableModels = models
                                    if geminiConfig.selectedModel.isEmpty, let first = models.first {
                                        geminiConfig.selectedModel = first
                                        saveGemini()
                                    }
                                    geminiStatus = "Found \(models.count) models."
                                case .failure(let err):
                                    geminiStatus = "Model check failed: \(err)"
                                }
                            }
                        }
                    }
                    .disabled(!hasStoredKey)

                    if !availableModels.isEmpty {
                        Picker("Model", selection: $geminiConfig.selectedModel) {
                            ForEach(availableModels, id: \.self) { m in
                                Text(m).tag(m)
                            }
                        }
                        .onChange(of: geminiConfig.selectedModel) { _, _ in saveGemini() }
                    }

                    if !geminiStatus.isEmpty {
                        Text(geminiStatus)
                            .font(.footnote)
                            .foregroundColor(.cyan)
                    }
                }

                Section("Manual AI Fix Preview Test") {
                    TextField("Snippet to fix", text: $aiTestInput)
                    Button("Preview AI Fix") {
                        let req = GeminiFixRequest(snippet: aiTestInput, contextSnapshotBefore: aiTestInput, revision: 1)
                        geminiService.requestManualFix(request: req, config: geminiConfig, currentStateProvider: { (aiTestInput, 1) }) { res in
                            DispatchQueue.main.async {
                                switch res {
                                case .success(let out): aiTestOutput = out
                                case .failure(let err): aiTestOutput = "Error: \(err)"
                                }
                            }
                        }
                    }
                    if !aiTestOutput.isEmpty {
                        Text("Result: \(aiTestOutput)")
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("AI & Privacy")
        }
    }

    private func saveLayout() {
        AppGroupStorage.saveSizeConfig(sizeConfig, to: defaults)
    }

    private func saveGemini() {
        AppGroupStorage.saveGeminiConfig(geminiConfig, to: defaults)
    }
}
