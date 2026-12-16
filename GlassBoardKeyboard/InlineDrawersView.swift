import SwiftUI
import UIKit

enum ActiveInlineDrawer: Equatable {
    case clipboard
    case emojiGif
    case translate
}

struct InlineDrawerHostView: View {
    let drawer: ActiveInlineDrawer
    let hasFullAccess: Bool
    let clipboard: LocalClipboardStore
    let tenorService: TenorGIFService
    let geminiService: GeminiFixService
    let initialSnippet: String
    let contextFingerprint: String
    let onInsertText: (String) -> Void
    let onShowBanner: (String) -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 0.8)
                )

            switch drawer {
            case .clipboard:
                ClipboardDrawerContent(
                    hasFullAccess: hasFullAccess,
                    clipboard: clipboard,
                    onInsertText: onInsertText,
                    onShowBanner: onShowBanner,
                    onClose: onClose
                )
            case .emojiGif:
                EmojiGIFDrawerContent(
                    hasFullAccess: hasFullAccess,
                    tenorService: tenorService,
                    onInsertText: onInsertText,
                    onShowBanner: onShowBanner,
                    onClose: onClose
                )
            case .translate:
                TranslateDrawerContent(
                    hasFullAccess: hasFullAccess,
                    geminiService: geminiService,
                    initialSnippet: initialSnippet,
                    contextFingerprint: contextFingerprint,
                    onInsertText: onInsertText,
                    onClose: onClose
                )
            }
        }
        .padding(4)
    }
}

// MARK: - Clipboard (Text + Images)

private struct ClipboardDrawerContent: View {
    let hasFullAccess: Bool
    let clipboard: LocalClipboardStore
    let onInsertText: (String) -> Void
    let onShowBanner: (String) -> Void
    let onClose: () -> Void

    @State private var items: [ClipboardItem] = []

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text("Clipboard")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white)
                Button("Capture") {
                    if !hasFullAccess {
                        onShowBanner("Enable Allow Full Access for system pasteboard capture")
                        return
                    }
                    if clipboard.captureFromSystemPasteboardOnTap(hasFullAccess: hasFullAccess) != nil {
                        items = clipboard.loadItems()
                        onShowBanner("Captured from pasteboard")
                    } else {
                        onShowBanner("Nothing new in pasteboard")
                    }
                }
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.cyan.opacity(0.28)))
                .foregroundColor(.white)

                Spacer()

                Button("Clear All") {
                    clipboard.clearAll()
                    items = []
                }
                .font(.caption2)
                .foregroundColor(.red.opacity(0.9))

                Button("Done", action: onClose)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.cyan)
            }

            if !hasFullAccess {
                Text("Full Access OFF: Showing local saved snippets. Enable Allow Full Access for system text/image pasteboard capture.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.62))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            ScrollView {
                LazyVStack(spacing: 6) {
                    if items.isEmpty {
                        Text("No clipboard items yet. Unpinned items expire after 24h.")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.6))
                            .padding(.top, 16)
                    }
                    ForEach(items) { item in
                        HStack(spacing: 8) {
                            Button {
                                if item.kind == .image {
                                    if clipboard.copyImageToPasteboard(item, hasFullAccess: hasFullAccess) {
                                        onShowBanner("Image copied — tap Paste in app")
                                    } else {
                                        onShowBanner("Enable Allow Full Access to copy images")
                                    }
                                } else if let text = item.text {
                                    onInsertText(text)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    if item.kind == .image, let img = clipboard.loadImage(for: item) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 44, height: 36)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                        Text("Image (\(item.imageWidth ?? 0)×\(item.imageHeight ?? 0))")
                                            .font(.caption2)
                                            .foregroundColor(.white)
                                    } else {
                                        Text(item.text ?? "")
                                            .font(.caption2)
                                            .foregroundColor(.white)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                }
                            }

                            Button {
                                clipboard.togglePin(id: item.id)
                                items = clipboard.loadItems()
                            } label: {
                                Image(systemName: item.pinned ? "pin.fill" : "pin")
                                    .font(.caption2)
                                    .foregroundColor(item.pinned ? .cyan : .white.opacity(0.5))
                            }

                            Button {
                                clipboard.deleteItem(id: item.id)
                                items = clipboard.loadItems()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.45))
                            }
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.09)))
                    }
                }
            }
        }
        .padding(8)
        .onAppear { items = clipboard.loadItems() }
    }
}

// MARK: - Emoji + GIF Drawer

private struct EmojiGIFDrawerContent: View {
    let hasFullAccess: Bool
    let tenorService: TenorGIFService
    let onInsertText: (String) -> Void
    let onShowBanner: (String) -> Void
    let onClose: () -> Void

    @State private var tab: Int = 0 // 0 = Emoji, 1 = GIF
    @State private var selectedCategory: EmojiCategory = .smileys
    @State private var gifQuery: String = ""
    @State private var gifs: [TenorGIFResult] = []
    @State private var gifStatus: String = ""
    @State private var isLoadingGIFs: Bool = false

    private let catalog = EmojiCatalog.shared

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Picker("Mode", selection: $tab) {
                    Text("Emoji").tag(0)
                    Text("GIF").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)

                Spacer()

                Button("ABC", action: onClose)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.14)))
                    .foregroundColor(.white)
            }

            if tab == 0 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(EmojiCategory.allCases) { cat in
                            Button(cat.rawValue) {
                                selectedCategory = cat
                            }
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(selectedCategory == cat ? Color.cyan.opacity(0.32) : Color.white.opacity(0.1)))
                            .foregroundColor(.white)
                        }
                    }
                }

                ScrollView {
                    let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
                    LazyVGrid(columns: cols, spacing: 6) {
                        ForEach(catalog.emojis(for: selectedCategory), id: \.self) { emoji in
                            Button {
                                catalog.recordUsed(emoji)
                                onInsertText(emoji)
                            } label: {
                                Text(emoji)
                                    .font(.system(size: 24))
                                    .frame(maxWidth: .infinity, minHeight: 34)
                            }
                        }
                    }
                }
            } else {
                if !hasFullAccess {
                    Spacer()
                    Text("GIF search requires Allow Full Access ON in iOS Settings + a Tenor API v2 key in the GlassBoard app.")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                    Spacer()
                } else if tenorService.loadAPIKey() == nil {
                    Spacer()
                    Text("Configure your free Tenor API v2 key in the GlassBoard app to enable GIF search.")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                    Spacer()
                } else {
                    HStack(spacing: 6) {
                        TextField("Search GIFs...", text: $gifQuery)
                            .font(.caption)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.12)))
                            .foregroundColor(.white)
                        Button("Go") {
                            Task { await loadGIFs() }
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.cyan.opacity(0.3)))
                        .foregroundColor(.white)
                    }

                    if isLoadingGIFs {
                        ProgressView().tint(.white)
                        Spacer()
                    } else if !gifStatus.isEmpty && gifs.isEmpty {
                        Text(gifStatus)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                    } else {
                        ScrollView {
                            let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 2)
                            LazyVGrid(columns: cols, spacing: 6) {
                                ForEach(gifs) { gif in
                                    Button {
                                        Task {
                                            do {
                                                try await tenorService.downloadAndCopyGIF(from: gif.gifURL, hasFullAccess: hasFullAccess)
                                                onShowBanner("GIF copied — tap Paste")
                                            } catch {
                                                onShowBanner("Failed to copy GIF")
                                            }
                                        }
                                    } label: {
                                        AsyncImage(url: gif.previewURL) { phase in
                                            switch phase {
                                            case .success(let image):
                                                image.resizable().scaledToFill()
                                            default:
                                                Color.white.opacity(0.08)
                                            }
                                        }
                                        .frame(height: 68)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(8)
        .onChange(of: tab) { _, newVal in
            if newVal == 1 && gifs.isEmpty && hasFullAccess && tenorService.loadAPIKey() != nil {
                Task { await loadGIFs() }
            }
        }
    }

    private func loadGIFs() async {
        isLoadingGIFs = true
        gifStatus = ""
        do {
            gifs = try await tenorService.search(query: gifQuery, hasFullAccess: hasFullAccess)
            if gifs.isEmpty { gifStatus = "No GIFs found." }
        } catch {
            gifStatus = "Offline or Tenor API error."
        }
        isLoadingGIFs = false
    }
}

// MARK: - Explicit Manual Translate Drawer

private struct TranslateDrawerContent: View {
    let hasFullAccess: Bool
    let geminiService: GeminiFixService
    let initialSnippet: String
    let contextFingerprint: String
    let onInsertText: (String) -> Void
    let onClose: () -> Void

    @State private var sourceLang: TranslationLanguage = .english
    @State private var targetLang: TranslationLanguage = .hinglish
    @State private var snippetText: String = ""
    @State private var translatedText: String = ""
    @State private var statusText: String = ""
    @State private var isRunning: Bool = false

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Manual Translate")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                Button("Done", action: onClose)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.cyan)
            }

            HStack(spacing: 6) {
                Picker("From", selection: $sourceLang) {
                    ForEach(TranslationLanguage.allCases) { lang in
                        Text(lang.rawValue).tag(lang)
                    }
                }
                .labelsHidden()
                .tint(.white)

                Image(systemName: "arrow.right")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.7))

                Picker("To", selection: $targetLang) {
                    ForEach(TranslationLanguage.allCases) { lang in
                        Text(lang.rawValue).tag(lang)
                    }
                }
                .labelsHidden()
                .tint(.white)
            }

            TextField("Snippet to translate (explicit send only)...", text: $snippetText)
                .font(.caption)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.12)))
                .foregroundColor(.white)

            HStack(spacing: 8) {
                Button(isRunning ? "Translating..." : "Translate") {
                    Task { await runTranslate() }
                }
                .disabled(isRunning || snippetText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.cyan.opacity(0.32)))
                .foregroundColor(.white)

                if !translatedText.isEmpty {
                    Button("Insert") {
                        onInsertText(translatedText)
                        onClose()
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.green.opacity(0.35)))
                    .foregroundColor(.white)
                }
                Spacer()
            }

            if !translatedText.isEmpty {
                ScrollView {
                    Text(translatedText)
                        .font(.caption)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                }
            } else if !statusText.isEmpty {
                Text(statusText)
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Requires Allow Full Access ON + Gemini disclosure accepted in GlassBoard app. Nothing is sent automatically.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 0)
        }
        .padding(8)
        .onAppear {
            snippetText = initialSnippet
        }
    }

    private func runTranslate() async {
        isRunning = true
        statusText = ""
        translatedText = ""
        let defaults = UserDefaults.standard
        geminiService.isEnabled = defaults.bool(forKey: "glassboard.gemini.enabled")
        geminiService.freeTierDisclosureAccepted = defaults.bool(forKey: "glassboard.gemini.disclosure")
        if let relay = defaults.string(forKey: "glassboard.gemini.relay"), let url = URL(string: relay) {
            geminiService.relayEndpointURL = url
        }

        let req = GeminiFixRequest(snippet: snippetText, contextFingerprint: contextFingerprint)
        do {
            let preview = try await geminiService.requestTranslation(
                req,
                from: sourceLang,
                to: targetLang,
                hasFullAccess: hasFullAccess
            )
            translatedText = preview.suggested
        } catch let err as GeminiFixError {
            switch err {
            case .fullAccessRequired: statusText = "Enable Allow Full Access in iOS Settings."
            case .disclosureNotAccepted: statusText = "Accept free-tier disclosure in GlassBoard app."
            case .missingCredentials: statusText = "Add Gemini API key or relay in GlassBoard app."
            case .quotaExceeded429: statusText = "Gemini quota exceeded (429). Try later."
            case .noNetwork: statusText = "Offline — translation unavailable."
            case .timeout: statusText = "Request timed out."
            default: statusText = "Translation failed (\(err))."
            }
        } catch {
            statusText = "Translation failed."
        }
        isRunning = false
    }
}
