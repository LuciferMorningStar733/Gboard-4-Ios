# GlassBoard — Physical-Device Acceptance Test Card (iPhone 14 Plus, iOS 27)

1. **SideStore Import**: Import `GlassBoard-unsigned.ipa` from the GitHub Actions artifact into SideStore. When prompted, select **Keep App Extensions** (use main profile or register App ID for extension).
2. **Enable Keyboard**: Open **Settings → General → Keyboard → Keyboards → Add New Keyboard → GlassBoard**. Leave **Allow Full Access OFF** initially.
3. **Offline Typing in Notes (Full Access OFF)**: Switch to GlassBoard via the globe key. Type `teh recieve in Ameerpet near Sanathnagar haan yaar colour organise`. Verify `teh → the`, `recieve → receive`, and zero alteration of protected tokens. Press Backspace immediately after an auto-correction to verify one-action undo.
4. **3 Modes, ₹ & Search**: Test Letters → `?123` (verify `₹` in slot 3 and `?` before Backspace) → `12/34` Numpad (verify left `+ - * /` rail, `1–9`, `%`, `␣`, `⌫`, wide `0`). Open Spotlight/App Store Search and verify bottom-right action shows the magnifier and triggers Search.
5. **Swipe & Two-Thumb Speed**: Swipe `hello`, `keyboard`, `yaar`. Type rapid alternating bursts to confirm zero missed taps and no accidental swipe triggers.
6. **Clipboard & Optional Gemini (Separate Pass)**: Test host-app saved snippets offline; optionally enable Allow Full Access only if you want tapped system pasteboard reads or manual **AI Fix** (after accepting the free-tier disclosure and adding your self-hosted relay URL or opt-in BYOK key). Remember to refresh in SideStore before the 7-day Personal Team expiry.
