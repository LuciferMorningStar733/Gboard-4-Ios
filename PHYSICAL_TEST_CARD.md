# One iPhone 14 Plus acceptance pass

Use this card only after a successful iPhoneOS archive and simulator review.

1. In Files, extract the Actions artifact and select the IPA in SideStore → My Apps → +. Keep Extensions if prompted. If SideStore offers several profiles, retain the keyboard and register its own ID if available. A build missing the extension fails this check. Refresh SideStore and GlassBoard before the expiry shown in My Apps.
2. Go to Settings → General → Keyboard → Keyboards → Add New Keyboard → GlassBoard. Leave Allow Full Access off. Switch with the globe in Notes. Turn on Airplane Mode.
3. Type “teh ” and immediately tap Backspace. Expect “the ” then “teh ”. Type “recieve ”, “Ameerpet Sanathnagar haan yaar colour organise” and an email. Move the cursor mid-word. Check that no unrelated text disappears. Enter “GachibowliX” three times and reopen the keyboard.
4. Alternate thumbs rapidly. Double-tap Shift. Hold Delete. Swipe hello and keyboard. Try emoji. In the gear editor swap H with Q, swipe hello, then Reset. Check all height presets and rotate the phone. Look for dropped keys, wrong order or clipping.
5. Check ?123 → ₹ and ? before Delete → 12/34 → operators, space, wide 0 and !?#. Try a Search field and Notes Return. Only the host decides whether a newline initiates a search.
6. Separately test app snippet copy and normal Paste. Optionally enable Full Access and test Capture with text and an image, pin, delete and clear. Copy the image then use Paste in the destination. Restore networking only for a manual, non-sensitive AI test. Review the preview before copying or inserting. Disable Full Access again if desired.

## Rapid typing and symbol repair acceptance

- In Settings, turn on Statistics and diagnostics → Measure stalls and swipe routing. Note the starting “Rapid rollovers protected” and swipe counters. Do not type sensitive material to test.
- With Swipe typing and Autocorrect enabled, type “I am typing very quickly. The battery and keyboard are working perfectly, welcome to the typing test.” Five times at normal speed, then five times as fast as comfortably possible, alternating thumbs. Note unexpected letters, missing spaces, decoded ghost words or cursor jumps. Repeat once with Swipe typing disabled: if only the swipe-enabled run produces ghost words, share that fact along with the before/after diagnostic counters. The counters store aggregate counts only, not text or touch trajectories. If errors persist with Swipe typing disabled, repeat the same sentence once with Autocorrect also disabled to separate raw neighbouring-key hits from automatic word replacement.
- Test intentional standalone swipes (e.g. hello and keyboard), and an established longer glide followed by a separate tap. Verify fast overlapping taps appear once each in touch-down order, with no unexpected full-word swipe decode.
- Tap ?123 → 2 → 5 → % and expect exactly “25%”. Hold 5 to insert another %. Hold % for underscore; switch to More symbols to see underscore directly, and hold underscore for Δ. Confirm the number pad percent still works. In the key editor, verify prior custom arrangements are retained.
- Retake the rapid sample in Notes and in the app where the original issue occurred. The native/synthetic tests cannot establish actual thumb coordinates or UIKit event delivery on an iPhone, so the device comparison is the acceptance gate.

## Perceived tap response

- In the same app, repeat a neutral sentence at normal speed and then as fast as comfortable using Synapse and a reference keyboard. Do not compare a cold keyboard launch against one already warmed up.
- Enable “Measure stalls, input timing and swipe routing” in Synapse. Note initial counts/averages or reset counters if desired (resetting counters does not remove the tap map). Type the neutral sentence five times in Notes and five times in the originally affected app, with Swipe typing on, then once with it off. Capture the Diagnostics panel.
- Finger contact duration measures the expected wait from touch-down to release for literal keys; the keyboard deliberately does not insert on touch-down because a gesture can turn into a glide, long hold or cancellation. Touch-down handling measures synchronous feedback preparation; release-to-ordered-delivery measures processing/rollover waiting; before insertion and host insertion call separate local work from the synchronous proxy call; waiting for swipe result indicates the intentional decode barrier. The immediate proxy context match rate can reveal lagging or bounded/unavailable host context but does not establish screen-render latency.
- Screen recording can compare visible popup and text timings to within approximately one frame, but does not measure physical touch or haptic onset. Compare under identical conditions, and share any diagnosed stage that is consistently over a frame (about 16.7 ms on a 60 Hz screen).
- Also verify long press/flick, an intentional standalone swipe, rapid overlapping taps, backspace repeat, Space trackpad, field switch, selection/cursor movement and cancelled touches. No earlier touch should be inserted after it is cancelled or delivered into another document.

## App-only local calibration and practice (Beta 60+)

In Synapse → Typing → Playground → Local typing practice and calibration, label the keyboard you manually selected. Enable autocorrect, English (India), normal typing field. The 15 controls match the Android standalone calibrator; type the exact raw word then Space without tapping a suggestion. Failed raw observation is an invalid attempt, not a score. First three and >=12/15 repaired passes this **practice calibration only**, never matched Android Gboard.

The separate original copy prompts include English, Roman Hindi/Hinglish, Dakhani, CLI, symbols, emoji and casual language. Label tap or swipe, type them yourself without paste or dictation, and submit each once. Approximate gross WPM measures first-to-last host text edit, not physical contact time; character/word edit counts compare final text to the displayed synthetic prompt. Copy/share aggregate report only if desired. No entry text, touch traces, device identifier, storage, analytics or automatic upload. Practice is not a fresh sealed matched benchmark or proof of Spotlight/host-app reliability. Keep the above real app/device acceptance steps.

Beta 61+: An app interruption during an unfinished control or timed copy prompt invalidates that attempt. Retry it rather than scoring time spent outside the practice view. This is still open practice and self-reported keyboard selection, not evidence of physical matched accuracy.
