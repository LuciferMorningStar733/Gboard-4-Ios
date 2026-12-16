import SwiftUI
import UIKit
import LiquidBoardCore

final class KeyboardViewModel: ObservableObject {
    @Published var mode: KeyboardMode = .letters
    @Published var shiftState: ShiftState = .off
    @Published var sizeConfig: KeyboardSizeConfiguration
    @Published var contextAction: ContextActionKind = .returnKey
    @Published var candidates: [CorrectionCandidate] = []
    @Published var isShowingCandidates: Bool = false
    @Published var activeKeyPopup: (key: KeySpec, rect: CGRect)? = nil
    @Published var longPressPopover: (key: KeySpec, rect: CGRect, options: [String])? = nil
    @Published var pressedKeyIDs: Set<String> = []
    @Published var swipeTrail: [CGPoint] = []
    @Published var undoRecord: UndoRecord? = nil
    @Published var statusBanner: String? = nil
    @Published var activeDrawer: ToolbarAction? = nil
    @Published var needsGlobeSwitch: Bool = false

    let dictionary: DictionaryStore
    let engine: OfflineAutocorrectEngine
    let swipeDecoder: SwipeDecoder
    let clipboardStore: ClipboardStore
    let geminiService: GeminiService
    var geminiConfig: GeminiConfig

    private let sharedDefaults: UserDefaults

    init() {
        // Use standard defaults; if App Group is provisioned in the build, AppGroupStorage uses it,
        // otherwise it falls back cleanly to local extension storage without requiring entitlements.
        let defaults = AppGroupStorage.resolvedDefaults()
        self.sharedDefaults = defaults
        self.dictionary = DictionaryStore(defaults: defaults)
        self.engine = OfflineAutocorrectEngine(dictionary: dictionary)
        self.swipeDecoder = SwipeDecoder(dictionary: dictionary)
        self.clipboardStore = ClipboardStore(defaults: defaults)
        self.geminiService = GeminiService()
        self.sizeConfig = AppGroupStorage.loadSizeConfig(from: defaults)
        self.geminiConfig = AppGroupStorage.loadGeminiConfig(from: defaults)
        self.engine.autocorrectEnabled = defaults.object(forKey: "liquidboard.autocorrectEnabled") as? Bool ?? true
        self.engine.learningEnabled = defaults.object(forKey: "liquidboard.learningEnabled") as? Bool ?? true
        self.engine.swipeEnabled = defaults.object(forKey: "liquidboard.swipeEnabled") as? Bool ?? true
    }

    func reloadSettings() {
        sizeConfig = AppGroupStorage.loadSizeConfig(from: sharedDefaults)
        geminiConfig = AppGroupStorage.loadGeminiConfig(from: sharedDefaults)
        engine.autocorrectEnabled = sharedDefaults.object(forKey: "liquidboard.autocorrectEnabled") as? Bool ?? true
        engine.learningEnabled = sharedDefaults.object(forKey: "liquidboard.learningEnabled") as? Bool ?? true
        engine.swipeEnabled = sharedDefaults.object(forKey: "liquidboard.swipeEnabled") as? Bool ?? true
    }

    func showBanner(_ text: String) {
        statusBanner = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            if self?.statusBanner == text {
                self?.statusBanner = nil
            }
        }
    }
}
