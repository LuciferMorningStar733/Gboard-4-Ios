import Foundation
import CoreGraphics

public enum KeyboardMode: String, Codable, CaseIterable, Sendable {
    case letters
    case symbols
    case symbolsSecondary // Inferred layer (no reference photo supplied)
    case numberPad
}

public enum HeightPreset: String, Codable, CaseIterable, Sendable {
    case compact
    case reference
    case tall

    public var displayName: String {
        switch self {
        case .compact: return "Compact"
        case .reference: return "Reference"
        case .tall: return "Tall"
        }
    }

    /// Portrait keyboard total height (toolbar + key area) in points for iPhone 14 Plus (428pt wide).
    /// Low-profile default is Compact (256pt) vs Reference (278pt) vs Tall (304pt).
    public var basePortraitHeight: CGFloat {
        switch self {
        case .compact: return 256
        case .reference: return 278
        case .tall: return 304
        }
    }
}

public enum KeyKind: String, Codable, Sendable {
    case character
    case shift
    case backspace
    case modeSwitch
    case emoji
    case space
    case contextAction
    case operatorRail
    case numpadSpace
}

public enum KeyVisualStyle: String, Codable, Sendable {
    case primaryKey
    case modifierKey
    case pillAccentKey
    case actionKey
    case operatorRailItem
}

public struct NormalizedRect: Codable, Equatable, Sendable {
    public let x: CGFloat
    public let y: CGFloat
    public let width: CGFloat
    public let height: CGFloat

    public var centerX: CGFloat { x + width * 0.5 }
    public var centerY: CGFloat { y + height * 0.5 }

    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public func rect(in size: CGSize) -> CGRect {
        CGRect(
            x: x * size.width,
            y: y * size.height,
            width: width * size.width,
            height: height * size.height
        )
    }
}

public struct KeySpec: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let shiftedLabel: String?
    public let output: String
    public let shiftedOutput: String?
    public let longPressOptions: [String]
    public let kind: KeyKind
    public let style: KeyVisualStyle
    /// Normalized to usable keyboard area (x in 0..1 of width, y in 0..1 of total height).
    public let frame: NormalizedRect
    public let targetMode: KeyboardMode?
    public let voiceOverLabel: String

    public init(
        id: String,
        label: String,
        shiftedLabel: String? = nil,
        output: String = "",
        shiftedOutput: String? = nil,
        longPressOptions: [String] = [],
        kind: KeyKind = .character,
        style: KeyVisualStyle = .primaryKey,
        frame: NormalizedRect,
        targetMode: KeyboardMode? = nil,
        voiceOverLabel: String? = nil
    ) {
        self.id = id
        self.label = label
        self.shiftedLabel = shiftedLabel
        self.output = output.isEmpty && kind == .character ? label : output
        self.shiftedOutput = shiftedOutput
        self.longPressOptions = longPressOptions
        self.kind = kind
        self.style = style
        self.frame = frame
        self.targetMode = targetMode
        self.voiceOverLabel = voiceOverLabel ?? label
    }
}

public struct KeyboardSizeConfiguration: Codable, Equatable, Sendable {
    public var preset: HeightPreset
    /// Fine height adjustment in points (-24 ... +28).
    public var fineHeightOffset: CGFloat
    public var glassEnabled: Bool

    public init(
        preset: HeightPreset = .compact,
        fineHeightOffset: CGFloat = 0,
        glassEnabled: Bool = true
    ) {
        self.preset = preset
        self.fineHeightOffset = min(28, max(-24, fineHeightOffset))
        self.glassEnabled = glassEnabled
    }

    /// Computes safe keyboard height for portrait or landscape without clipping.
    /// Horizontal key centers are never altered by height presets.
    public func resolvedHeight(forUsableWidth width: CGFloat, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            // Landscape on iPhone 14 Plus (926pt wide, 428pt tall): keep compact so host app remains visible.
            return min(210, max(168, width * 0.22))
        }
        let base = preset.basePortraitHeight + fineHeightOffset
        return min(340, max(224, base))
    }

    public var toolbarHeightRatio: CGFloat {
        0.175
    }
}

public enum KeyboardLayoutSpec {
    /// Standard 10-column X positions measured from rectified Gboard photos.
    public static let tenColumnX: [CGFloat] = (0..<10).map { 0.018 + CGFloat($0) * 0.097 }
    public static let standardKeyWidth: CGFloat = 0.084
    public static let homeRowInset: CGFloat = 0.0485

    public static func keys(for mode: KeyboardMode) -> [KeySpec] {
        switch mode {
        case .letters:
            return lettersKeys
        case .symbols:
            return symbolsKeys
        case .symbolsSecondary:
            return secondarySymbolsKeys
        case .numberPad:
            return numberPadKeys
        }
    }

    public static let lettersKeys: [KeySpec] = {
        var keys: [KeySpec] = []
        let numRow = Array("1234567890")
        let topRow = Array("qwertyuiop")
        let midRow = Array("asdfghjkl")
        let botRow = Array("zxcvbnm")

        let numberLongPress: [String: [String]] = [
            "1": ["¹", "½", "⅓", "¼"],
            "2": ["²", "⅔"],
            "3": ["³", "¾"],
            "0": ["°", "∅"]
        ]
        let letterLongPress: [String: [String]] = [
            "a": ["à", "á", "â", "ä", "æ", "ã", "å", "ā"],
            "e": ["è", "é", "ê", "ë", "ē"],
            "i": ["ì", "í", "î", "ï", "ī"],
            "o": ["ò", "ó", "ô", "ö", "ø", "õ", "ō"],
            "u": ["ù", "ú", "û", "ü", "ū"],
            "c": ["ç", "ć", "č"],
            "n": ["ñ", "ń"],
            "s": ["ß", "ś", "š"],
            "y": ["ÿ"],
            "z": ["ž", "ź", "ż"]
        ]

        for (i, ch) in numRow.enumerated() {
            let s = String(ch)
            keys.append(KeySpec(
                id: "num_\(s)",
                label: s,
                output: s,
                longPressOptions: numberLongPress[s] ?? [],
                frame: NormalizedRect(x: tenColumnX[i], y: 0.195, width: standardKeyWidth, height: 0.138)
            ))
        }

        for (i, ch) in topRow.enumerated() {
            let s = String(ch)
            keys.append(KeySpec(
                id: "top_\(s)",
                label: s,
                shiftedLabel: s.uppercased(),
                output: s,
                shiftedOutput: s.uppercased(),
                longPressOptions: letterLongPress[s] ?? [],
                frame: NormalizedRect(x: tenColumnX[i], y: 0.355, width: standardKeyWidth, height: 0.144)
            ))
        }

        for (i, ch) in midRow.enumerated() {
            let s = String(ch)
            keys.append(KeySpec(
                id: "mid_\(s)",
                label: s,
                shiftedLabel: s.uppercased(),
                output: s,
                shiftedOutput: s.uppercased(),
                longPressOptions: letterLongPress[s] ?? [],
                frame: NormalizedRect(x: tenColumnX[i] + homeRowInset, y: 0.520, width: standardKeyWidth, height: 0.141)
            ))
        }

        keys.append(KeySpec(
            id: "letters_shift",
            label: "⇧",
            kind: .shift,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.018, y: 0.682, width: 0.130, height: 0.138),
            voiceOverLabel: "Shift"
        ))

        for (i, ch) in botRow.enumerated() {
            let s = String(ch)
            keys.append(KeySpec(
                id: "bot_\(s)",
                label: s,
                shiftedLabel: s.uppercased(),
                output: s,
                shiftedOutput: s.uppercased(),
                longPressOptions: letterLongPress[s] ?? [],
                frame: NormalizedRect(x: tenColumnX[i + 1] + homeRowInset, y: 0.682, width: standardKeyWidth, height: 0.138)
            ))
        }

        keys.append(KeySpec(
            id: "letters_bs",
            label: "⌫",
            kind: .backspace,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.854, y: 0.682, width: 0.130, height: 0.138),
            voiceOverLabel: "Backspace"
        ))

        keys.append(contentsOf: [
            KeySpec(
                id: "letters_sym",
                label: "?123",
                kind: .modeSwitch,
                style: .pillAccentKey,
                frame: NormalizedRect(x: 0.018, y: 0.842, width: 0.138, height: 0.135),
                targetMode: .symbols,
                voiceOverLabel: "Symbols"
            ),
            KeySpec(
                id: "letters_comma",
                label: ",",
                output: ",",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.169, y: 0.842, width: 0.075, height: 0.135),
                voiceOverLabel: "Comma"
            ),
            KeySpec(
                id: "letters_emoji",
                label: "☺",
                kind: .emoji,
                style: .modifierKey,
                frame: NormalizedRect(x: 0.257, y: 0.842, width: 0.087, height: 0.135),
                voiceOverLabel: "Emoji"
            ),
            KeySpec(
                id: "letters_space",
                label: "",
                output: " ",
                kind: .space,
                style: .primaryKey,
                frame: NormalizedRect(x: 0.357, y: 0.842, width: 0.381, height: 0.135),
                voiceOverLabel: "Space"
            ),
            KeySpec(
                id: "letters_period",
                label: ".",
                output: ".",
                longPressOptions: [".", "!", "?", ",", "'", "\"", "-", "/", "@"],
                style: .modifierKey,
                frame: NormalizedRect(x: 0.751, y: 0.842, width: 0.087, height: 0.135),
                voiceOverLabel: "Period"
            ),
            KeySpec(
                id: "letters_action",
                label: "⏎",
                kind: .contextAction,
                style: .actionKey,
                frame: NormalizedRect(x: 0.851, y: 0.842, width: 0.133, height: 0.135),
                voiceOverLabel: "Return"
            )
        ])
        return keys
    }()

    public static let symbolsKeys: [KeySpec] = {
        var keys: [KeySpec] = []
        let numRow = Array("1234567890")
        let symRow1 = ["@", "#", "₹", "_", "&", "-", "+", "(", ")", "/"]
        let symRow2 = ["*", "\"", "'", ":", ";", "!", "?"]

        for (i, ch) in numRow.enumerated() {
            let s = String(ch)
            keys.append(KeySpec(
                id: "sym_num_\(s)",
                label: s,
                output: s,
                frame: NormalizedRect(x: tenColumnX[i], y: 0.220, width: standardKeyWidth, height: 0.145)
            ))
        }

        for (i, s) in symRow1.enumerated() {
            let lp: [String] = s == "₹" ? ["$", "€", "£", "¥"] : (s == "-" ? ["–", "—", "•"] : [])
            keys.append(KeySpec(
                id: "sym_r1_\(i)",
                label: s,
                output: s,
                longPressOptions: lp,
                frame: NormalizedRect(x: tenColumnX[i], y: 0.438, width: standardKeyWidth, height: 0.145)
            ))
        }

        keys.append(KeySpec(
            id: "sym_more",
            label: "=\\<",
            kind: .modeSwitch,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.018, y: 0.638, width: 0.130, height: 0.145),
            targetMode: .symbolsSecondary,
            voiceOverLabel: "More symbols"
        ))

        for (i, s) in symRow2.enumerated() {
            keys.append(KeySpec(
                id: "sym_r2_\(i)",
                label: s,
                output: s,
                frame: NormalizedRect(x: tenColumnX[i + 1] + homeRowInset, y: 0.638, width: standardKeyWidth, height: 0.145)
            ))
        }

        keys.append(KeySpec(
            id: "sym_bs",
            label: "⌫",
            kind: .backspace,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.854, y: 0.638, width: 0.130, height: 0.145),
            voiceOverLabel: "Backspace"
        ))

        keys.append(contentsOf: [
            KeySpec(
                id: "sym_abc",
                label: "ABC",
                kind: .modeSwitch,
                style: .pillAccentKey,
                frame: NormalizedRect(x: 0.018, y: 0.842, width: 0.138, height: 0.135),
                targetMode: .letters,
                voiceOverLabel: "Letters"
            ),
            KeySpec(
                id: "sym_comma",
                label: ",",
                output: ",",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.169, y: 0.842, width: 0.075, height: 0.135),
                voiceOverLabel: "Comma"
            ),
            KeySpec(
                id: "sym_numpad",
                label: "12\n34",
                kind: .modeSwitch,
                style: .modifierKey,
                frame: NormalizedRect(x: 0.257, y: 0.842, width: 0.087, height: 0.135),
                targetMode: .numberPad,
                voiceOverLabel: "Number pad"
            ),
            KeySpec(
                id: "sym_space",
                label: "",
                output: " ",
                kind: .space,
                style: .primaryKey,
                frame: NormalizedRect(x: 0.357, y: 0.842, width: 0.381, height: 0.135),
                voiceOverLabel: "Space"
            ),
            KeySpec(
                id: "sym_period",
                label: ".",
                output: ".",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.751, y: 0.842, width: 0.087, height: 0.135),
                voiceOverLabel: "Period"
            ),
            KeySpec(
                id: "sym_action",
                label: "⏎",
                kind: .contextAction,
                style: .actionKey,
                frame: NormalizedRect(x: 0.851, y: 0.842, width: 0.133, height: 0.135),
                voiceOverLabel: "Return"
            )
        ])
        return keys
    }()

    /// Inferred secondary symbols layer (no reference photo supplied).
    /// Preserves exact 4-row geometry and bottom row of Symbols mode.
    public static let secondarySymbolsKeys: [KeySpec] = {
        var keys: [KeySpec] = []
        let row0 = ["~", "`", "|", "•", "√", "π", "÷", "×", "§", "Δ"]
        let row1 = ["£", "€", "$", "¢", "^", "°", "=", "{", "}", "\\"]
        let row2 = ["©", "®", "™", "✓", "[", "]", "<", ">"]

        for (i, s) in row0.enumerated() {
            keys.append(KeySpec(
                id: "sym2_r0_\(i)",
                label: s,
                output: s,
                frame: NormalizedRect(x: tenColumnX[i], y: 0.220, width: standardKeyWidth, height: 0.145)
            ))
        }

        for (i, s) in row1.enumerated() {
            keys.append(KeySpec(
                id: "sym2_r1_\(i)",
                label: s,
                output: s,
                frame: NormalizedRect(x: tenColumnX[i], y: 0.438, width: standardKeyWidth, height: 0.145)
            ))
        }

        keys.append(KeySpec(
            id: "sym2_back",
            label: "?123",
            kind: .modeSwitch,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.018, y: 0.638, width: 0.130, height: 0.145),
            targetMode: .symbols,
            voiceOverLabel: "Primary symbols"
        ))

        for (i, s) in row2.prefix(7).enumerated() {
            keys.append(KeySpec(
                id: "sym2_r2_\(i)",
                label: s,
                output: s,
                frame: NormalizedRect(x: tenColumnX[i + 1] + homeRowInset, y: 0.638, width: standardKeyWidth, height: 0.145)
            ))
        }

        keys.append(KeySpec(
            id: "sym2_bs",
            label: "⌫",
            kind: .backspace,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.854, y: 0.638, width: 0.130, height: 0.145),
            voiceOverLabel: "Backspace"
        ))

        keys.append(contentsOf: [
            KeySpec(
                id: "sym2_abc",
                label: "ABC",
                kind: .modeSwitch,
                style: .pillAccentKey,
                frame: NormalizedRect(x: 0.018, y: 0.842, width: 0.138, height: 0.135),
                targetMode: .letters,
                voiceOverLabel: "Letters"
            ),
            KeySpec(
                id: "sym2_comma",
                label: ",",
                output: ",",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.169, y: 0.842, width: 0.075, height: 0.135),
                voiceOverLabel: "Comma"
            ),
            KeySpec(
                id: "sym2_numpad",
                label: "12\n34",
                kind: .modeSwitch,
                style: .modifierKey,
                frame: NormalizedRect(x: 0.257, y: 0.842, width: 0.087, height: 0.135),
                targetMode: .numberPad,
                voiceOverLabel: "Number pad"
            ),
            KeySpec(
                id: "sym2_space",
                label: "",
                output: " ",
                kind: .space,
                style: .primaryKey,
                frame: NormalizedRect(x: 0.357, y: 0.842, width: 0.381, height: 0.135),
                voiceOverLabel: "Space"
            ),
            KeySpec(
                id: "sym2_period",
                label: ".",
                output: ".",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.751, y: 0.842, width: 0.087, height: 0.135),
                voiceOverLabel: "Period"
            ),
            KeySpec(
                id: "sym2_action",
                label: "⏎",
                kind: .contextAction,
                style: .actionKey,
                frame: NormalizedRect(x: 0.851, y: 0.842, width: 0.133, height: 0.135),
                voiceOverLabel: "Return"
            )
        ])
        return keys
    }()

    public static let numberPadKeys: [KeySpec] = {
        var keys: [KeySpec] = []

        // Left operator rail (+, -, *, /)
        let ops = ["+", "-", "*", "/"]
        for (i, op) in ops.enumerated() {
            keys.append(KeySpec(
                id: "pad_op_\(i)",
                label: op,
                output: op,
                kind: .operatorRail,
                style: .operatorRailItem,
                frame: NormalizedRect(x: 0.014, y: 0.220 + CGFloat(i) * 0.154, width: 0.134, height: 0.148)
            ))
        }

        // Center 3x3 digits
        let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
        for (r, row) in rows.enumerated() {
            for (c, digit) in row.enumerated() {
                keys.append(KeySpec(
                    id: "pad_\(digit)",
                    label: digit,
                    output: digit,
                    style: .primaryKey,
                    frame: NormalizedRect(
                        x: 0.162 + CGFloat(c) * 0.232,
                        y: 0.220 + CGFloat(r) * 0.212,
                        width: 0.218,
                        height: 0.194
                    )
                ))
            }
        }

        // Right rail: %, bracketed space glyph (⊔), Backspace
        keys.append(KeySpec(
            id: "pad_percent",
            label: "%",
            output: "%",
            style: .modifierKey,
            frame: NormalizedRect(x: 0.858, y: 0.220, width: 0.128, height: 0.194),
            voiceOverLabel: "Percent"
        ))
        keys.append(KeySpec(
            id: "pad_space",
            label: "␣",
            output: " ",
            kind: .numpadSpace,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.858, y: 0.432, width: 0.128, height: 0.194),
            voiceOverLabel: "Space"
        ))
        keys.append(KeySpec(
            id: "pad_bs",
            label: "⌫",
            kind: .backspace,
            style: .modifierKey,
            frame: NormalizedRect(x: 0.858, y: 0.644, width: 0.128, height: 0.194),
            voiceOverLabel: "Backspace"
        ))

        // Bottom row: ABC | , | !?# | wide 0 | = | . | context action
        keys.append(contentsOf: [
            KeySpec(
                id: "pad_abc",
                label: "ABC",
                kind: .modeSwitch,
                style: .pillAccentKey,
                frame: NormalizedRect(x: 0.014, y: 0.858, width: 0.134, height: 0.130),
                targetMode: .letters,
                voiceOverLabel: "Letters"
            ),
            KeySpec(
                id: "pad_comma",
                label: ",",
                output: ",",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.162, y: 0.858, width: 0.088, height: 0.130),
                voiceOverLabel: "Comma"
            ),
            KeySpec(
                id: "pad_sym",
                label: "!?#",
                kind: .modeSwitch,
                style: .modifierKey,
                frame: NormalizedRect(x: 0.264, y: 0.858, width: 0.116, height: 0.130),
                targetMode: .symbols,
                voiceOverLabel: "Symbols"
            ),
            KeySpec(
                id: "pad_0",
                label: "0",
                output: "0",
                style: .primaryKey,
                frame: NormalizedRect(x: 0.394, y: 0.858, width: 0.218, height: 0.130)
            ),
            KeySpec(
                id: "pad_eq",
                label: "=",
                output: "=",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.626, y: 0.858, width: 0.104, height: 0.130),
                voiceOverLabel: "Equals"
            ),
            KeySpec(
                id: "pad_dot",
                label: ".",
                output: ".",
                style: .modifierKey,
                frame: NormalizedRect(x: 0.744, y: 0.858, width: 0.100, height: 0.130),
                voiceOverLabel: "Period"
            ),
            KeySpec(
                id: "pad_action",
                label: "⏎",
                kind: .contextAction,
                style: .actionKey,
                frame: NormalizedRect(x: 0.858, y: 0.858, width: 0.128, height: 0.130),
                voiceOverLabel: "Return"
            )
        ])

        return keys
    }()
}
