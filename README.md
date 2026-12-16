# GlassBoard

**Native iOS Keyboard Extension (`UIInputViewController`) • Sub-Millisecond C++17 SymSpell + SHARK2 Engine • Apple Liquid Glass UI**

GlassBoard brings precision 1:1 perspective-matched mobile keyboard geometry to iOS with a dark translucent Liquid Glass surface, an offline-first 76k-word `en-IN` + Hinglish + technical/slang autocorrect and swipe engine, on-device adaptive learning, text + image clipboard history, offline emoji + optional GIF search, and explicit manual-only AI translation/fix.

---

## Core Architecture

```
GlassBoard/
├── CoreEngine/                 # C++17 SymSpell 1-delete index + SHARK2 swipe decoder
│   ├── GlassBoardEngine.hpp
│   ├── GlassBoardEngine.cpp
│   ├── GlassBoardBridge.h      # Objective-C/Swift C-ABI bridge
│   └── benchmark_and_tests.cpp
├── Shared/
│   ├── lexicon_en_in.tsv       # 76,827-word seed (en-IN, Hinglish, Deccani, Tech, Slang)
│   ├── layout_spec.json        # Normalized [0, 1] perspective-rectified key geometry
│   ├── LayoutSpec.swift        # Compact / Reference / Tall presets (locked horizontal centers)
│   ├── AdaptiveLearningStore.swift # 100% local persistent learning, pins, bigrams, rejections
│   ├── LocalClipboardStore.swift   # Local text + image clipboard with 24h expiry & pinning
│   ├── EmojiCatalog.swift      # Offline Apple Color Emoji categories
│   ├── TenorGIFService.swift   # Optional Keychain-backed Tenor API v2 GIF search
│   └── GeminiFixService.swift  # Optional manual-only AI Fix & 6-language Translate
├── GlassBoardKeyboard/         # UIInputViewController extension (RequestsOpenAccess = false)
├── GlassBoardApp/              # Host app: onboarding, presets, dictionary, playground, privacy
└── GlassBoardTests/            # XCTest suite
```

---

## Key Features

### 1. Perspective-Matched 3-Page Geometry + Liquid Glass
- **Letters, Symbols, and Number Pad:** Normalized from perspective-rectified reference geometry (`docs/overlays/`).
  - **Letters:** Permanent `1–0` number row, QWERTY with inset home row, Shift / double-tap Caps Lock, `?123`, `,`, Emoji, wide Spacebar, `.`, and dynamic `returnKeyType` context action (Search magnifier, Go, Done, Send, Next, Return).
  - **Symbols:** `1–0`, `@ # ₹ _ & - + ( ) /`, `=\<`, `* " ' : ; ! ?` (with `?` immediately before Backspace), `ABC`, `,`, `12/34` numpad toggle.
  - **Number Pad:** Dedicated left operator rail (`+ - * /`), centered `1–9` grid, right rail (`%`, `␣`, `⌫`), and bottom row (`ABC`, `,`, `!?#`, wide `0`, `=`, `.`, context action).
- **Surface-Level Liquid Glass:** Dark charcoal/slate translucent surface with subtle rim highlights, respecting `Reduce Motion`, `Reduce Transparency`, and increased contrast. Key geometry is 100% identical with Glass ON or OFF.
- **Low-Profile Default:** `Compact` (`256 pt`), `Reference` (`278 pt`), and `Tall` (`304 pt`) presets plus fine height adjustment; horizontal key centers never shift.

### 2. Offline 76k-Word Engine & On-Device Adaptive Learning
- **Sub-Millisecond Lookup:** C++17 SymSpell 1-delete hash index over **76,827** seed words (`English`, `en-IN`, `Hinglish/Deccani`, `Techie/Modding`, and `Internet Slang`).
- **Smart Restorations:** Contraction restoration (`dont` → `don't`, `im` → `I'm`, `cant` → `can't`, `youre` → `you're`) and missed-space splitting (`inthe` → `in the`, `thankyou` → `thank you`, `alot` → `a lot`).
- **SHARK2 Swipe Decoder:** Resampled 24-point location + shape path matching with short-tap rejection.
- **On-Device Adaptive Learning:** Automatically learns new words after consistent use (≥ 2 occurrences), boosts accepted bigrams, and suppresses rejected corrections triggered via one-action undo—100% local, zero cloud sync or telemetry.
- **Protected Tokens:** Preserves URLs, emails, OTPs, numbers, code identifiers (`camelCase`, `snake_case`), repeated expressive letters (`hiiii`, `noooo`), `en-IN` spellings (`colour`, `organise`), and Indian place/slang tokens (`Ameerpet`, `Sanathnagar`, `Balanagar`, `haan`, `yaar`, `bava`, `macha`).

### 3. Benchmark Results (Local C++17 Host Verification)
| Metric | Measured Result |
| :--- | :--- |
| Seed Vocabulary Loaded | `76,827` words (`452.01 ms` cold load) |
| Top-1 Correction Accuracy | `44 / 45` (`97.78%`) |
| Top-3 Recall | `44 / 45` (`97.78%`) |
| Auto-Apply Precision | `42 / 42` (`100.00%`) |
| Auto-Apply Coverage | `42 / 45` (`93.33%`) |
| Protected / Slang / Tech False Fixes | `0 / 43` (`0.00%`) |
| Swipe Top-1 (English + Tech + Slang) | `8 / 8` (`100%`) |
| Mean Suggest Latency | `22.36 µs / token` (`0.022 ms`) |
| Mean Swipe Decode Latency | `249.88 µs / gesture` (`0.25 ms`) |

### 4. Privacy-First Drawers (Full Access OFF vs ON)
- **Works with `Allow Full Access` OFF:** All 3 keyboard pages, swipe typing, offline autocorrect, on-device adaptive learning, native Apple Color Emoji drawer, and host-saved text snippets.
- **Optional (`Allow Full Access` ON):**
  - **Clipboard (Text + Images):** Explicit tap-only capture from `UIPasteboard.general` (zero background polling), local sandbox image storage, pinning, and 24-hour auto-expiry for unpinned items.
  - **GIF Search:** Optional Tenor API v2 integration using your own Keychain-stored runtime API key (`com.compuserve.gif` copy).
  - **Inline Translate & AI Fix:** Explicit manual-only translation (`English`, `Hindi`, `Hinglish`, `Telugu`, `Tamil`, `Urdu`) and snippet polish via your runtime Gemini API key (with live `/v1beta/models` discovery) or self-hosted HTTPS relay, gated behind a visible free-tier disclosure.

---

## SideStore Installation

1. Download **`GlassBoard-unsigned.ipa`** from the [Releases](../../releases) page.
2. Open **SideStore** on your iPhone and import `GlassBoard-unsigned.ipa` (choose **Keep App Extensions** if prompted).
3. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard…** and select **GlassBoard**.
4. Leave **Allow Full Access OFF** for pure offline typing, or enable it only if you want system pasteboard capture, Tenor GIF search, and manual Gemini Translate/AI Fix.
5. Refresh in SideStore before the 7-day Personal Team expiry.

---

## License & Attribution
See [ATTRIBUTION.md](ATTRIBUTION.md) for dictionary and icon notices. No proprietary keyboard binaries, artwork, or hardcoded API keys are included.
