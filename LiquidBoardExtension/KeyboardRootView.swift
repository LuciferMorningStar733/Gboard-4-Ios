import SwiftUI
import LiquidBoardCore

struct KeyboardRootView: View {
    @ObservedObject var viewModel: KeyboardViewModel
    let onKeyDown: (KeySpec, CGRect) -> Void
    let onKeyTap: (KeySpec) -> Void
    let onKeyUp: (KeySpec) -> Void
    let onLongPressTrigger: (KeySpec, CGRect) -> Void
    let onLongPressSelect: (String) -> Void
    let onSwipeMoved: ([SwipePoint], [CGPoint]) -> Void
    let onSwipeEnded: ([SwipePoint]) -> Void
    let onRepeatBackspace: () -> Void
    let onCandidateTap: (CorrectionCandidate) -> Void
    let onUndoTap: () -> Void
    let onToolbarAction: (ToolbarAction) -> Void
    let onPasteSnippet: (String) -> Void
    let onPasteSystemClipboard: () -> Void
    let onRequestManualAIFix: () -> Void
    let onApplyAIFix: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    @State private var aiPreviewOriginal: String = ""
    @State private var aiPreviewResult: String? = nil
    @State private var aiPreviewError: String? = nil

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let keys = KeyboardLayoutSpec.keys(for: viewModel.mode)
            let toolbarHeight = size.height * viewModel.sizeConfig.toolbarHeightRatio

            ZStack(alignment: .topLeading) {
                // Surface-level Liquid Glass or lightweight translucent fallback (never per-key blur)
                surfaceBackground(size: size)

                VStack(spacing: 0) {
                    toolbarView(width: size.width, height: toolbarHeight)
                        .frame(width: size.width, height: toolbarHeight)

                    Spacer(minLength: 0)
                }

                // Exact normalized keycap layer (positions identical with glass ON or OFF)
                ForEach(keys) { key in
                    let rect = key.frame.rect(in: size)
                    keyView(for: key, rect: rect)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .accessibilityLabel(key.voiceOverLabel)
                }

                // Swipe trail overlay
                if viewModel.swipeTrail.count > 1 {
                    Path { path in
                        path.move(to: viewModel.swipeTrail[0])
                        for pt in viewModel.swipeTrail.dropFirst() {
                            path.addLine(to: pt)
                        }
                    }
                    .stroke(Color.cyan.opacity(0.65), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .allowsHitTesting(false)
                }

                // Multi-touch hit-testing overlay
                MultiTouchOverlayRepresentable(
                    keys: keys,
                    swipeEnabled: viewModel.engine.swipeEnabled && viewModel.mode == .letters,
                    onKeyDown: onKeyDown,
                    onKeyTap: onKeyTap,
                    onKeyUp: onKeyUp,
                    onLongPressTrigger: onLongPressTrigger,
                    onSwipeMoved: onSwipeMoved,
                    onSwipeEnded: onSwipeEnded,
                    onRepeatBackspace: onRepeatBackspace
                )
                .frame(width: size.width, height: size.height)

                // Keypress popup inside extension bounds
                if let popup = viewModel.activeKeyPopup,
                   popup.key.kind == .character,
                   viewModel.longPressPopover == nil {
                    let popW = max(popup.rect.width * 1.25, 36)
                    let popH = max(popup.rect.height * 1.15, 42)
                    let clampedX = min(max(popup.rect.midX, popW / 2 + 4), size.width - popW / 2 - 4)
                    let clampedY = max(popup.rect.minY - popH * 0.55, popH / 2 + 2)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.24, green: 0.26, blue: 0.31))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.white.opacity(0.28), lineWidth: 1)
                        )
                        .overlay(
                            Text(displayLabel(for: popup.key))
                                .font(.system(size: 24, weight: .medium))
                                .foregroundColor(.white)
                        )
                        .frame(width: popW, height: popH)
                        .position(x: clampedX, y: clampedY)
                        .allowsHitTesting(false)
                }

                // Long-press accent/punctuation popover
                if let lp = viewModel.longPressPopover {
                    longPressView(lp: lp, containerSize: size)
                }

                // Optional Clipboard / Translate / Menu drawer
                if let drawer = viewModel.activeDrawer {
                    drawerOverlay(drawer: drawer, size: size)
                }

                // Transient honest status banner (e.g. dictation hint)
                if let banner = viewModel.statusBanner {
                    Text(banner)
                        .font(.caption.weight(.medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.black.opacity(0.82)))
                        .position(x: size.width / 2, y: toolbarHeight + 18)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    @ViewBuilder
    private func surfaceBackground(size: CGSize) -> some View {
        let baseDark = Color(red: 0.095, green: 0.105, blue: 0.125)
        if viewModel.sizeConfig.glassEnabled && !reduceTransparency {
            ZStack {
                baseDark.opacity(0.76)
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .opacity(0.72)
                LinearGradient(
                    colors: [Color.white.opacity(0.08), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 1.5)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(width: size.width, height: size.height)
        } else {
            baseDark
                .frame(width: size.width, height: size.height)
        }
    }

    @ViewBuilder
    private func toolbarView(width: CGFloat, height: CGFloat) -> some View {
        HStack(spacing: 0) {
            if viewModel.isShowingCandidates && (!viewModel.candidates.isEmpty || viewModel.undoRecord != nil) {
                Button {
                    viewModel.isShowingCandidates = false
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .frame(width: 34, height: height)
                }
                .accessibilityLabel("Show toolbar")

                if viewModel.undoRecord != nil {
                    Button(action: onUndoTap) {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                    .padding(.trailing, 4)
                }

                ForEach(Array(viewModel.candidates.prefix(3).enumerated()), id: \.offset) { idx, cand in
                    Button {
                        onCandidateTap(cand)
                    } label: {
                        Text(cand.word)
                            .font(.system(size: 15, weight: idx == 0 ? .semibold : .regular))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, maxHeight: height)
                    }
                    if idx < min(2, viewModel.candidates.count - 1) {
                        Divider()
                            .frame(height: height * 0.45)
                            .background(Color.white.opacity(0.15))
                    }
                }
            } else {
                // Reference 5-icon toolbar: Grid/Menu | Clipboard | Translate | Settings | Dictation or Globe
                toolbarButton(systemName: "square.grid.2x2.fill", label: "Menu") {
                    onToolbarAction(.menu)
                }
                toolbarButton(systemName: "doc.on.clipboard", label: "Clipboard") {
                    onToolbarAction(.clipboard)
                }
                toolbarButton(systemName: "character.bubble", label: "Translate or AI Fix") {
                    onToolbarAction(.translate)
                }
                toolbarButton(systemName: "gearshape.fill", label: "Settings") {
                    onToolbarAction(.settings)
                }

                if viewModel.mode == .symbolsSecondary {
                    Text("Inferred")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.55))
                        .padding(.horizontal, 5)
                }

                Button {
                    onToolbarAction(.dictationOrSwitch)
                } label: {
                    Image(systemName: viewModel.needsGlobeSwitch ? "globe" : "mic.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.92))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.14)))
                }
                .frame(maxWidth: .infinity, maxHeight: height)
                .accessibilityLabel(viewModel.needsGlobeSwitch ? "Next Keyboard" : "System Dictation Hint")
            }
        }
        .padding(.horizontal, 6)
    }

    private func toolbarButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(.white.opacity(0.92))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func keyView(for key: KeySpec, rect: CGRect) -> some View {
        let isPressed = viewModel.pressedKeyIDs.contains(key.id)
        let cornerRadius: CGFloat = (key.style == .pillAccentKey || key.style == .actionKey) ? min(rect.height * 0.48, 22) : 8

        let fillColor: Color = {
            if isPressed { return Color.white.opacity(0.32) }
            switch key.style {
            case .primaryKey:
                return Color(red: 0.21, green: 0.225, blue: 0.26).opacity(reduceTransparency ? 1.0 : 0.88)
            case .modifierKey:
                return Color(red: 0.155, green: 0.168, blue: 0.20).opacity(reduceTransparency ? 1.0 : 0.88)
            case .pillAccentKey:
                return Color(red: 0.18, green: 0.20, blue: 0.25).opacity(reduceTransparency ? 1.0 : 0.92)
            case .actionKey:
                return Color(red: 0.24, green: 0.27, blue: 0.34).opacity(reduceTransparency ? 1.0 : 0.94)
            case .operatorRailItem:
                return Color(red: 0.19, green: 0.205, blue: 0.245).opacity(reduceTransparency ? 1.0 : 0.90)
            }
        }()

        let rimOpacity: Double = contrast == .increased ? 0.35 : (viewModel.sizeConfig.glassEnabled ? 0.16 : 0.08)

        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(rimOpacity), lineWidth: 0.8)
            )
            .overlay(keyLabelView(for: key, rect: rect))
            .scaleEffect((isPressed && !reduceMotion) ? 0.95 : 1.0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.06), value: isPressed)
    }

    @ViewBuilder
    private func keyLabelView(for key: KeySpec, rect: CGRect) -> some View {
        switch key.kind {
        case .shift:
            let icon = viewModel.shiftState == .capsLocked ? "capslock.fill" : (viewModel.shiftState == .shifted ? "shift.fill" : "shift")
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(viewModel.shiftState == .off ? .white : .cyan)
        case .backspace:
            Image(systemName: "delete.left")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(.white)
        case .emoji:
            Image(systemName: "face.smiling")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(.white)
        case .contextAction:
            Image(systemName: viewModel.contextAction.symbolName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
        case .numpadSpace:
            // Matches bracket space glyph in reference numpad photo
            Text("␣")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white)
        case .space:
            Text(viewModel.mode == .letters ? "English (IN)" : "")
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(.white.opacity(0.45))
        default:
            let text = displayLabel(for: key)
            let fontSize: CGFloat = key.id.hasPrefix("pad_") && key.label.count == 1 ? 22 : (text.count > 2 ? 13 : 18)
            Text(text)
                .font(.system(size: fontSize, weight: .regular))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
    }

    private func displayLabel(for key: KeySpec) -> String {
        if viewModel.shiftState.isUppercased, let shifted = key.shiftedLabel {
            return shifted
        }
        return key.label
    }

    @ViewBuilder
    private func longPressView(lp: (key: KeySpec, rect: CGRect, options: [String]), containerSize: CGSize) -> some View {
        let count = CGFloat(lp.options.count)
        let itemW: CGFloat = 34
        let totalW = count * itemW + 12
        let clampedX = min(max(lp.rect.midX, totalW / 2 + 4), containerSize.width - totalW / 2 - 4)
        let y = max(lp.rect.minY - 28, 24)

        HStack(spacing: 4) {
            ForEach(lp.options, id: \.self) { opt in
                Button {
                    onLongPressSelect(opt)
                } label: {
                    Text(opt)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: itemW - 4, height: 36)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.14)))
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(red: 0.16, green: 0.18, blue: 0.22))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.25), lineWidth: 1))
        )
        .position(x: clampedX, y: y)
    }

    @ViewBuilder
    private func drawerOverlay(drawer: ToolbarAction, size: CGSize) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(drawerTitle(drawer))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                Button("Close") {
                    viewModel.activeDrawer = nil
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(.cyan)
            }
            Divider().background(Color.white.opacity(0.2))

            if drawer == .clipboard {
                HStack {
                    Button("Paste System Clipboard") {
                        onPasteSystemClipboard()
                        viewModel.activeDrawer = nil
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.cyan.opacity(0.25)))
                    .foregroundColor(.white)

                    Spacer()

                    Button("Clear All") {
                        viewModel.clipboardStore.clearAll()
                        viewModel.objectWillChange.send()
                    }
                    .font(.caption)
                    .foregroundColor(.red.opacity(0.9))
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        if viewModel.clipboardStore.snippets.isEmpty {
                            Text("No saved snippets yet. Add snippets in the LiquidBoard app or tap Paste System Clipboard.")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.65))
                        }
                        ForEach(viewModel.clipboardStore.snippets) { item in
                            Button {
                                onPasteSnippet(item.text)
                                viewModel.activeDrawer = nil
                            } label: {
                                HStack {
                                    Text(item.text)
                                        .font(.caption)
                                        .foregroundColor(.white)
                                        .lineLimit(2)
                                    Spacer()
                                    if item.isPinned {
                                        Image(systemName: "pin.fill")
                                            .font(.caption2)
                                            .foregroundColor(.cyan)
                                    }
                                }
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.1)))
                            }
                        }
                    }
                }
            } else if drawer == .translate {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Manual AI Fix is optional and off by default. Nothing is sent automatically.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.75))
                    Button("Preview & Run Manual AI Fix") {
                        onRequestManualAIFix()
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.cyan.opacity(0.28)))
                    .foregroundColor(.white)
                }
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Height Preset")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                    HStack {
                        ForEach(HeightPreset.allCases, id: \.self) { preset in
                            Button(preset.displayName) {
                                viewModel.sizeConfig.preset = preset
                                AppGroupStorage.saveSizeConfig(viewModel.sizeConfig, to: AppGroupStorage.resolvedDefaults())
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(viewModel.sizeConfig.preset == preset ? Color.cyan.opacity(0.35) : Color.white.opacity(0.12)))
                            .foregroundColor(.white)
                        }
                    }
                    Toggle("Liquid Glass", isOn: Binding(
                        get: { viewModel.sizeConfig.glassEnabled },
                        set: { val in
                            viewModel.sizeConfig.glassEnabled = val
                            AppGroupStorage.saveSizeConfig(viewModel.sizeConfig, to: AppGroupStorage.resolvedDefaults())
                        }
                    ))
                    .font(.caption)
                    .foregroundColor(.white)
                    Spacer()
                }
            }
        }
        .padding(12)
        .frame(width: size.width, height: size.height)
        .background(Color(red: 0.08, green: 0.09, blue: 0.11).opacity(0.96))
    }

    private func drawerTitle(_ action: ToolbarAction) -> String {
        switch action {
        case .clipboard: return "Clipboard & Snippets"
        case .translate: return "Manual AI Fix"
        case .settings, .menu: return "Quick Layout Settings"
        case .dictationOrSwitch: return "Keyboard"
        }
    }
}
