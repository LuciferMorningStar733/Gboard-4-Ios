# LiquidBoard

Native iOS keyboard extension (`UIInputViewController`) + SwiftUI host app matching your 3 reference layouts with a dark Liquid Glass surface, offline `en-IN` + Hinglish autocorrect & swipe typing, and optional manual Gemini AI Fix.

## SideStore Installation & Physical Test Card
1. **Install in SideStore:** Import `LiquidBoard-unsigned.ipa` in SideStore. If prompted about app extensions, choose **Keep Extensions**.
2. **Enable Keyboard:** Go to `Settings → General → Keyboard → Keyboards → Add New Keyboard…` and select **LiquidBoard**. Leave **Allow Full Access OFF** for offline testing.
3. **Notes Offline Test (Full Access OFF):** Open Notes, switch to LiquidBoard, and test:
   - `teh` + Space → `the`, `recieve` + Space → `receive`
   - `Ameerpet`, `Sanathnagar`, `haan`, `yaar` remain untouched
   - Immediate Backspace after auto-replace triggers one-action undo
   - Swipe typing across letters + Shift / double-tap Caps Lock + long-press `₹` / accents
   - Symbols (`?` before `⌫`, `₹`, `12/34`) and Number Pad (`+ - * /` rail, `1-9`, `% ␣ ⌫`, `0 = .`)
4. **Search Field Test:** Open Spotlight or a Search field and verify the bottom-right context action shows the **Search** magnifier.
5. **Optional Clipboard & Gemini AI Fix:** Test saved snippets in the host app Playground, and optionally configure BYOK or a self-hosted HTTPS relay in the **AI & Privacy** tab.
