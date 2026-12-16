<div align="center">

<img src="docs/overlays/hero_banner.png" alt="GlassBoard Hero Banner" width="820"/>

# GlassBoard

**Native iOS Keyboard Extension • Sub-Millisecond C++17 SymSpell + SHARK2 Engine • Apple Liquid Glass UI**

![Platform](https://img.shields.io/badge/iOS-18%2B%20%2F%2027-0ea5e9?style=flat-square&logo=apple)
![Engine](https://img.shields.io/badge/Core-C%2B%2B17%20SymSpell%20%2B%20SHARK2-6366f1?style=flat-square)
![Lexicon](https://img.shields.io/badge/Seed%20Lexicon-76%2C827%20Words%20(en--IN%20%2B%20Hinglish)-10b981?style=flat-square)
![Latency](https://img.shields.io/badge/Lookup%20Latency-22.36%20%C2%B5s%2Ftoken-f59e0b?style=flat-square)
![Privacy](https://img.shields.io/badge/Offline--First-Full%20Access%20Optional-64748b?style=flat-square)
![Distribution](https://img.shields.io/badge/SideStore-IPA%20Ready-38bdf8?style=flat-square)

</div>

---

## Visual Preview & Perspective-Matched Geometry

GlassBoard maps 1:1 perspective-rectified key geometry onto a dark translucent Apple Liquid Glass surface. Horizontal key centers remain locked across **Compact** (`256 pt` default), **Reference** (`278 pt`), and **Tall** (`304 pt`) height presets, and identical whether Glass is ON or OFF.

<p align="center">
  <img src="docs/overlays/preview_compact_and_typing.png" alt="GlassBoard Compact Low-Profile & Live Typing Preview" width="760"/>
  <br/>
  <em>Compact Low-Profile Layout & Live 3-Candidate Suggestion Strip</em>
</p>

| Letters Mode (44 Keys) | Symbols Mode (35 Keys) | Number Pad Mode (23 Keys) |
| :---: | :---: | :---: |
| <img src="docs/overlays/overlay_letters.png" alt="Letters Overlay" width="260"/> | <img src="docs/overlays/overlay_symbols.png" alt="Symbols Overlay" width="260"/> | <img src="docs/overlays/overlay_numpad.png" alt="Number Pad Overlay" width="260"/> |
| Permanent `1–0` row, QWERTY with inset home row, Shift / double-tap Caps, `?123`, `,`, Emoji, Space, `.`, Context Action | `1–0`, `@ # ₹ _ & - + ( ) /`, `=\<`, `* " ' : ; ! ?` (`?` before `⌫`), `ABC`, `,`, `12/34` | Left `+ - * /` operator rail, `1–9` grid, right `%` / `␣` / `⌫` rail, `ABC`, `,`, `!?#`, wide `0`, `=`, `.` |

---

## Architecture & Data Flow

```mermaid
flowchart LR
    Touch["Multi-Touch Canvas<br/>(Two-Thumb + Swipe)"] --> Insert["Immediate Literal Insert<br/>textDocumentProxy"]
    Touch --> Core["C++17 CoreEngine<br/>76,827-Word SymSpell + SHARK2"]
    Core --> Strip["3-Candidate Strip<br/>& Auto-Replace Gate"]
    Core <--> Learn["AdaptiveLearningStore<br/>Local Words, Bigrams, Rejections"]

    Toolbar["Fixed-Height Toolbar"] --> Clip["Clipboard Drawer<br/>Text + Sandbox Images (24h)"]
    Toolbar --> Emoji["Emoji / GIF Drawer<br/>Offline Emoji + Optional Tenor"]
    Toolbar --> Trans["Manual Translate Drawer<br/>6 Languages (Explicit Only)"]

    style Core fill:#1e293b,stroke:#38bdf8,color:#f8fafc
    style Learn fill:#1e293b,stroke:#34d399,color:#f8fafc
    style Insert fill:#0f172a,stroke:#64748b,color:#f8fafc
```

```
GlassBoard/
├── CoreEngine/                     # C++17 SymSpell 1-delete index + SHARK2 swipe decoder
│   ├── GlassBoardEngine.hpp
│   ├── GlassBoardEngine.cpp
│   ├── GlassBoardBridge.h          # Objective-C/Swift C-ABI bridge
│   └── benchmark_and_tests.cpp
├── Shared/
│   ├── lexicon_en_in.tsv           # 76,827-word seed (en-IN, Hinglish, Deccani, Tech, Slang)
│   ├── layout_spec.json            # Normalized [0, 1] perspective-rectified key geometry
│   ├── LayoutSpec.swift            # Compact / Reference / Tall presets (locked horizontal centers)
│   ├── AdaptiveLearningStore.swift # 100% local persistent learning, pins, bigrams, rejections
│   ├── LocalClipboardStore.swift   # Local text + image clipboard with 24h expiry & pinning
│   ├── EmojiCatalog.swift          # Offline Apple Color Emoji categories
│   ├── TenorGIFService.swift       # Optional Keychain-backed Tenor API v2 GIF search
│   └── GeminiFixService.swift      # Optional manual-only AI Fix & 6-language Translate
├── GlassBoardKeyboard/             # UIInputViewController extension (RequestsOpenAccess = false)
├── GlassBoardApp/                  # Host app: onboarding, presets, dictionary, playground, privacy
└── GlassBoardTests/                # XCTest suite
```

---

## Offline Engine & Benchmark Results

Verified locally via `CoreEngine/benchmark_and_tests.cpp` against the 76,827-word `en-IN` + Hinglish + Techie + Internet Slang seed:

| Metric | Measured Result | Target |
| :--- | :--- | :--- |
| **Seed Vocabulary Loaded** | `76,827` words (`452.01 ms` cold load) | `>= 75,000` words |
| **Top-1 Correction Accuracy** | `44 / 45` (`97.78%`) | High-accuracy offline |
| **Top-3 Recall** | `44 / 45` (`97.78%`) | Candidate strip coverage |
| **Auto-Apply Precision** | `42 / 42` (`100.00%`) | `>= 97.0%` |
| **Auto-Apply Coverage** | `42 / 45` (`93.33%`) | Non-trivial auto-apply |
| **Protected / Slang / Tech False Fixes** | `0 / 43` (`0.00%`) | `0%` false corrections |
| **Swipe Top-1 (English + Tech + Slang)** | `8 / 8` (`100%`) | SHARK2 path + shape |
| **Mean Suggest Latency** | `22.36 µs / token` (`0.022 ms`) | `< 1 ms / token` |
| **Mean Swipe Decode Latency** | `249.88 µs / gesture` (`0.25 ms`) | Real-time 120Hz |

### Intelligence Highlights
- **Contractions & Splits:** `dont` → `don't`, `im` → `I'm`, `cant` → `can't`, `youre` → `you're`, `inthe` → `in the`, `thankyou` → `thank you`, `alot` → `a lot`.
- **On-Device Adaptive Learning:** Automatically learns new words after consistent use (`>= 2` occurrences), boosts accepted bigrams, and suppresses rejected corrections triggered via one-action undo—100% local, zero cloud sync or telemetry.
- **Protected Tokens:** Preserves URLs, emails, OTPs, numbers, code identifiers (`camelCase`, `snake_case`), repeated expressive letters (`hiiii`, `noooo`), `en-IN` spellings (`colour`, `organise`), and Indian place/slang tokens (`Ameerpet`, `Sanathnagar`, `Balanagar`, `haan`, `yaar`, `bava`, `macha`).

---

## Privacy & Capability Matrix

| Feature / Drawer | `Allow Full Access` **OFF** | `Allow Full Access` **ON** |
| :--- | :--- | :--- |
| **3-Page Keyboard + Swipe + Autocorrect** | 100% Functional | 100% Functional |
| **On-Device Adaptive Learning** | 100% Functional (Local) | 100% Functional (Local) |
| **Emoji Tab (`[Emoji \| GIF]`)** | 100% Functional (Offline) | 100% Functional |
| **GIF Tab (Tenor API v2)** | Shows setup prompt | Live search + `com.compuserve.gif` copy (Keychain key) |
| **Clipboard (Text + Images)** | Host-saved snippets | Tap-only `UIPasteboard` capture + image copy (24h expiry) |
| **Inline Translate & AI Fix** | Blocked (no network) | Explicit manual preview (`English`, `Hindi`, `Hinglish`, `Telugu`, `Tamil`, `Urdu`) |

---

## SideStore Installation

1. Download **`GlassBoard-unsigned.ipa`** from the [Releases](../../releases) page.
2. Open **SideStore** on your iPhone and import `GlassBoard-unsigned.ipa` (**Keep App Extensions** if prompted).
3. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard…** → **GlassBoard**.
4. Leave **Allow Full Access OFF** for pure offline typing, or enable it only for system pasteboard capture, Tenor GIF search, and manual Gemini Translate/AI Fix.
5. Refresh in SideStore before the 7-day Personal Team expiry.

---

## License & Attribution
See [ATTRIBUTION.md](ATTRIBUTION.md) for dictionary and icon notices. No proprietary keyboard binaries, artwork, or hardcoded API keys are included.
