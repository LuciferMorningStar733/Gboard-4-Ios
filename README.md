# GlassBoard · private source build

The supplied ZIP is the base for this working tree. Its dictionary matches the separately supplied TSV byte for byte. See ATTRIBUTION.md before any distribution. The build branch is isolated from the default branch. No signing material, API key, App Group or shared Keychain entitlement is included.

## Build status

Consult the GitHub Actions run for this commit for archive and test status. The pre-existing public Gboard-4-Ios run 49903862890 on acc77a2aec6372f99a325e95cc0a54539e3b3766 failed in GlassBoardTests.swift line 75, checking GachibowliX after two observations. Packaging was skipped. That revision differs from the upload. Its results do not validate this build. The replacement stores observations before promoting at three uses, permits mixed case and tests persistence with a fresh profile. Review the new test after a real Xcode run.

The included workflow is build-only. Push the project contents at repository root on a branch matching glassboard-audit-* in an authorized repository, or dispatch the workflow once it is on the default branch. It uses macOS 26, Xcode 26.3 and XcodeGen from Homebrew. It runs the C++ tests, archives for generic iPhoneOS, checks arm64, platform, identifiers, resource files and keyboard principal class, then archives Payload/GlassBoard.app/PlugIns/GlassBoardKeyboard.appex with its host. The unsigned IPA artifact has a SHA-256 and a commit record. The simulator step creates an iPhone 14 Plus using a compatible installed runtime and exports an xcresult plus hosted-controller screenshots. A missing runtime fails that step. Check simulator success before treating the earlier IPA artifact as tested. No Releases or store uploads.

## Test evidence

Run bash Tests/verify-local.sh from project root with Bash, a C++17 compiler, Python 3 with NumPy and Node 22+. See docs/verification.txt for exact local output. Tests/geometry.py recomputes plane transforms and writes docs/key-measurements.csv. Run node Tests/render.cjs PHOTO_DIRECTORY OUTPUT.png with @napi-rs/canvas and the three named attachments for the comparison sheet. No photos are included in this source snapshot.

| Linux test | Top 1 | Top 3 | Precision | Coverage | Clean changes |
| --- | --- | --- | --- | --- | --- |
| Supplied cases, revised ambiguous wont expectation | 44/45 | 44/45 | 37/37 | 37/45 | 0/43 |
| Additional typed cases | 33/36 | 34/36 | 27/27 | 27/36 | 0/113 |
| Development stress after tuning | 250/296 | 276/296 | 199/202 | 202/296 | 0/103 |
| Separate synthetic validation | 943/1021 | 980/1021 | 807/807 | 807/1021 | 0/343 |
| First exact adjacent swap baseline on validation | 332/1021 | 332/1021 | 332/353 | 353/1021 | 0/343 |

The seed has 76,827 rows. The additional fallback “lets” brings the runtime count to 76,828. The supplied and hand-written cases informed development, including a rule for “teh”. The initial stress run missed seven automatic changes. Requiring a larger lead over competing single edits reduced that to three. See docs/initial-stress.txt and docs/verification.txt. The separate validation used only lowercase non-proper entries above the seed's default frequency, five or more letters, excluding words found in earlier fixture files. It generated one adjacent swap, deletion and neighbouring-key substitution per word, skipping no-ops. See docs/validation.tsv. Seed-derived, isolated synthetic errors favour this algorithm. No comparison to Gboard, personal writing, natural error distribution or end-to-end accuracy is implied.

The Linux native benchmark peaked at 18.53 MiB. The validation process also holds a second lexicon for the baseline and peaked at 23.77 MiB. Timings exclude UIKit, Swift, network, profile hydration, real touch handling and rendering. The original eight swipe paths were synthetic. The current suite exercises 16 paths including loops. Decoding scores paths on demand using first and last letter buckets across the seed. The gear controls key-down haptic intensity, default 60%, zero disables it. Physical feedback depends on iOS and requires device verification. No universal iOS memory ceiling is assumed.

## Customise the keyboard

Tap the keyboard gear at rest and choose Customize keys. Drag any key onto another on the same page to swap, or tap the two in sequence. A tap selects a key for width adjustments with − and + where a neighbour can share space. The Symbol menu changes punctuation and operators. Undo and Reset affect the current page. Done returns to settings. Keys keep their own actions and swipe recognition uses the arranged letter centres. The globe remains available above the editor.

Choose a preset and use the slider or stepper for portrait heights from 224 to 344 pt. Landscape scales to fit. Use the keyboard gear for immediate offline changes. The host edits its own profile until transferred.

## Layout and typing

Coordinates are fractions of the keyboard canvas. Photo corners, visible key centres and widths were manually estimated with regular row spacing and slope fits. The homography maps each cropped keyboard to a unit rectangle. Centre error as a percentage of nominal usable width is 100 times hypot(deltaX, deltaY × 280/428). The reported maxima cover 44 letter-page keys, 35 symbols and 23 pad keys. Toolbar icons and iOS-owned insets are excluded. Calibration and comparison share the same photos. Rail divisions, blur-obscured glyphs and margins are estimates. The pad's open-top glyph sends an ASCII space. The secondary symbols page is inferred. The proof uses approximate icons and fonts. It is a geometry drawing, not a native screenshot.

Compact defaults to 248 pt, Reference 280 and Tall 312. Toolbar and key heights scale with the selected preset but do not shift when suggestions appear. Horizontal geometry is independent of glass and height. The globe occupies the microphone slot. The system controls its own bottom area. The action sends a newline and follows the field's return type. The host decides submission. Secure fields, some phone fields and apps that disallow extensions use Apple's keyboard.

Suggestions run on a serial worker. Insertions do not wait for the dictionary. The keyboard checks a small typo table and the loaded engine on word boundaries even if the suggestion view has not refreshed. It skips replacement if context is unavailable, text is selected, a suffix differs, or the cursor stamp changes. A period is literal to avoid changing potential domains. Undo requires an immediate matching stamp and retains the separator. Rejection suppresses further changes for that literal. Only the visible bounded context and document identifier are available. Identical repeated context cannot guarantee unique cursor identification. Long holds cycle accent choice by duration. Verify two-thumb ordering, rotation, VoiceOver, popups and physical swipes on device.

## Privacy and access

- Full Access off supports local typing, predictions, swipe, emoji and the keyboard gear controls. The adaptive profile uses the extension's own defaults. It holds at most 512 word counts and 768 pairs, plus rejections. Consistent entries promote after three observations or explicit acceptance. To disable this use the gear. Clear removes words, pairs and rejections. Persistence after SideStore refresh is untested.
- The app and keyboard have separate storage. Host profile controls do not directly change the keyboard. For round-trip editing with Full Access on, use Copy profile in the gear, Import profile in the app, edit, copy there and import back in the gear. Import replaces the receiving profile. The local pasteboard transfer expires after two minutes and contains readable personal vocabulary. Do not use it on a device where another app might read the pasteboard without your consent.
- Host snippets work separately with normal Copy and Paste. With Full Access, use manual capture or opt in to Save new copies for foreground pasteboard changes and the latest copy on return. This can store sensitive data. Filters are imperfect. iOS may prompt or deny reads. No background polling or Photos access. Use Capture, tap text to insert, or tap an image and Paste in the destination. Long-press for delete and pin. Unpinned history expires on the next store access after 24 hours. The store caps history at 30, text at 8,192 characters and still images at six megapixels. JPEG conversion drops transparency. Images live in purgeable app caches. GIF capture stores native GIF data up to 4 MB. Tenor shut down June 30, 2026. There is no live GIF search.
- AI Fix is a manual host action. Free service content may be reviewed or used for product improvement. Use only non-sensitive snippets. The filter blocks numbers and common credential markers but cannot identify every secret. Direct key storage uses device-only Keychain in the app, never the extension. Remove the key in the app and revoke it in Google AI Studio. No working key, quota, availability or signing behaviour has been verified. The app copies reviewed output instead of overwriting another app's document.
- Optional private relay setup uses relay/cloudflare-worker.js as a module Worker. Configure GEMINI_API_KEY and an independent random RELAY_TOKEN of at least 24 characters as server secrets. Disable request body logging. Use your own HTTPS endpoint and token in the app. No relay was deployed. For inline translation, copy the relay setup, open Translate with Full Access and load the setup. The transfer contains the relay credential, never Google's key. It expires from the local pasteboard in one minute. The extension retains it in memory for its session. Review the destination. Copy the intended snippet, load text, choose language, consent and send. Check the preview and tap Insert at the unchanged cursor. A changed context or missing context requires a fresh attempt. Rotate compromised tokens on your worker. No automatic network requests on normal typing.

## Platform references

- [Apple keyboard restrictions](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html)
- [Apple open access](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard)
- [SideStore](https://docs.sidestore.io/docs/faq.html)
- [Google models](https://ai.google.dev/api/models) and [terms](https://ai.google.dev/gemini-api/terms)
- [Google Tenor retirement](https://support.google.com/tenor/answer/10455265)

## EXPLICITLY NOT DONE

No physical install, SideStore re-signing, entitlement verification, iOS 27 compatibility result, actual width or inset measurement, device memory measurement or tap-to-insert latency. No live API calls, third-party app submission tests or verified upstream license chain. See PHYSICAL_TEST_CARD.md for the single device pass.

### Appearance in 1.0.4

Use the keyboard gear for live changes. Graphite, Ocean and Violet Glass share a 0–100% slider for key transparency, highlights and the grouped surface. This is a visual blend, not a system blur radius. Reduce Transparency or increased contrast forces solid fills. Classic Dark and Classic White stay opaque. The host app edits a separate exportable profile. Earlier profiles keep the Glass switch preference.

Key-down feedback uses a view-bound UIKit impact generator. Zero disables it, 10–30% selects light, 40–70% medium and 80–100% heavy. Use Test in the keyboard gear to check delivery on the device. UIKit does not report whether the phone physically vibrated. The keyboard does not require Full Access to request feedback.

### Offline swipes in 1.0.5

A compact statistical model learned from about 704k English tokens scores up to two preceding words. Local geometry alignment, seed frequency, conversational forms, chosen alternatives, pins and learned pairs also contribute. Full Access is unnecessary. One immediately following Backspace removes a swipe and its inserted leading space when the cursor and suffix still match. The noisy glide benchmark supplies the previous reference words for each trial. It measures isolated recognition with context and cannot measure cumulative sentence accuracy or real touches.

### Spacebar cursor in 1.0.6

Hold Space for 0.32 seconds until the keys dim. Slide left or right to move in the host text. Hold near a side edge for continuous movement. Slide up or down across explicit line breaks when the host exposes both sides. The proxy has no visual line geometry for soft wraps. Lifting ends cursor mode without inserting a space. Quick taps still insert spaces.

### Redline 1.0.7

The app uses the Redline icon. Choose Frost Glass from the keyboard gear and use the Glass slider. Existing explicit theme choices are retained. With Reduce Transparency or increased contrast the caps stay opaque. The amount of background detail visible depends on the system keyboard window.

Select text exposed by the host to choose Enhance, Professional or Geeky. Review before sending and before replacing. Live translation is per-session. Start live sends the dedicated 280-character draft after an 850 ms pause to Gemini until closed. Never type private content in that mode. Ordinary typing stays local. GlassBoard learns repeated manual correction choices when learning is enabled.

Tap sparkles for optional inline AI Fix. This direct personal-key mode needs Full Access and its own Keychain entry. Paste your Gemini key from AI Studio using the system Paste button inside AI Fix. Never type a key in a chat. Overwrite the clipboard after setup. The keyboard does not read clipboard history for AI Fix. For server-held credentials use the private relay mode in the app. Keys in the two sandboxes are separate. Remove each in its own panel and revoke credentials in Google AI Studio as needed.

The last word or a short phrase of up to ten words is shown locally. Review before approving and sending. Only send non-sensitive text. Heuristic filtering cannot detect every secret. Google may use unpaid inputs and outputs to improve products and human reviewers may see them. Review the result before applying. An optional explicit word mapping persists locally and can be forgotten from the gear. Profile exports include these mappings. No Gemini calls occur during regular typing.

### Redline 1.2.0

The suggestion strip keeps its controls while the local engine ranks candidates. A blue centre candidate indicates an upcoming automatic correction with highlighting enabled. Use the literal candidate to preserve spelling. Next words are manual choices ranked from local history and offline language statistics. Automatic sentence capitals can be corrected independently of manual Shift. A period waits for a following space so domain fragments remain literal. The additional two-delete index covers frequent longer words. Tests/bursts.cpp generates reproducible dual-error cases from the seed and excludes valid spellings. These cases are synthetic and are not a comparison with a commercial keyboard.

### Private SideStore source preparation

Run python Tests/make_source.py with three arguments, in order, the unsigned GlassBoard IPA path, a stable HTTPS base directory accessible to your iPhone, and a local output directory. The script writes source.json, a versioned IPA and Redline.png locally. It uploads nothing. Only serve these from an authorized private endpoint accessible to SideStore. The dictionary has unresolved distribution rights. Do not put tokens in the URL. Replace the feed last after both assets are available. Add the source.json URL once in SideStore. Updating an existing manual install may require installing through the source once with extensions retained. Back up your profile before changing signing identity. A source does not bypass signing or refresh requirements. No update checks run in the keyboard.

### 1.3.1 · Native glass

On iOS 26 or newer, Frosted and Clear use one UIGlassContainerEffect for the toolbar and key shapes. The canvas still owns touch handling. The glass slider controls tint, the field behind the keys and the contrast wash. Zero removes the effect group. The gear → Keys and Liquid Glass → Glass rendering selector switches between Clear, Frosted and Drawn. Drawn, classic colours, accessibility and heat fallbacks retain the original layout. iOS controls the backdrop available to the extension. A host app may supply a uniform background. Window previews are hosted controller captures in a test app, not screenshots of the system keyboard in another app.

### 1.3.1 • Swipe repair and Liquid Glass

Swipe ranking compares ordered paths on the active layout. A second spelling pass uses gesture bends and character transitions estimated from the seed to propose unseen words. Straight segments and doubled letters are ambiguous. Choose a suggestion to teach a spelling when Learning is enabled. Personal vocabulary, acceptance counts and preceding words affect later ranking locally. The engine does not retain raw paths.

With suggestions on, tap the sparkle after swiping to preview competing spellings. Only Send to Gemini transmits the displayed spellings to Google. Full Access and a keyboard Keychain key are required. Use spelling applies the reviewed word if the cursor still matches. No automatic online requests per swipe.

The regression trace in Tests/glide.cpp approximates visible bends, without touch timing or raw device coordinates from UIKit. Synthetic tests measure decoder behaviour only. Use Clear or Frosted with a glass theme to see the grouped native lenses. The system controls the available backdrop.

### 1.3.2 • Rapid taps and SideStore updates

The swipe trail and decoder now share a movement and timing gate. Nearby taps raise the threshold for a single stroke. Two overlapping touches cancel the trail immediately. A deliberate short swipe may need a longer hold. This does not add a timer to normal tap insertion.

The approved release branch glassboard-audit-taps-132 publishes successful, version-increased device builds after hosted tests. Other branches do not publish. Add https://github.com/LuciferMorningStar733/Gboard-4-Ios/releases/download/glassboard-ota/source.json once in SideStore or use GlassBoard → GlassBoard → Add GlassBoard to SideStore. A manual install may need to be updated through the source once. Keep Extensions and continue signing refreshes. The host links to SideStore. No code is downloaded by the keyboard.

### 1.4.0 • Typing and tools

* In the host Keyboard tab, pick a full-width portrait QWERTY screenshot. Mark Q, P, A, Z and Space. The preview fits the horizontal pitch, row offsets and a bounded overall height for a 428-point portrait display. It preserves the number row, toolbar and standard bottom controls. Use Apply and copy, then the keyboard gear → Import profile with Full Access within two minutes. Only geometry transfers. Reset screenshot geometry in the gear if needed.
* Drag Delete left to preview up to eight words, reverse before lifting to reduce or cancel, then release to commit. Ordinary Delete still undoes corrections. Enable downward symbol flicks in Long press and gestures. They are suppressed in rapid bursts. Adjust cursor step there too. A smaller step moves faster.
* Enable Quiet toolbar to hide idle actions. Tools and Settings stay available. Enhance → My voice uses only the selected text for the approved Gemini request.
* Mixed prediction supplements English with common Roman Telugu and Hinglish words and short transitions. This is a starter vocabulary, without script conversion. Disable under Typing.
* Clipboard supports local search of text, folder and media type. Hold a clip to file it. Expiry applies at the next access to unpinned clips. Image contents are not indexed. Pasteboard access still requires Full Access.
* Open the number pad, then the function icon. The scratch calculator applies multiplication and division before addition and subtraction. Percent divides an operand by 100. Insert commits only the result and checks the cursor.

### 1.4.1 · Typing stability
Completed touches have independent ordered slots so a recycled touch identity cannot strand later taps. Search-field selection changes during Backspace invalidate the pending edit. The keyboard shares a single seed engine within its process, skips superseded rankings and waits at most a requested 2 ms for a fallback correction at a boundary. It keeps literal text on timeout. A memory warning drops the glass layer for the remaining controller lifetime without saving a theme change. The hosted tests simulate callbacks and memory warnings. An actual process termination needs device logs to diagnose.

### 1.5.0 · Gesture and height controls
Use the grid menu → Height. Drag the centre handle up or down while the keys are visible, then tap Done to persist or Cancel to revert. The gear still offers Compact, Reference and Tall. Portrait spans 224–344 points. Landscape fits the same setting into 192–232 points.

Fast swipes use continuous sampled travel, key crossings and turns. Overlapping thumbs always take the tap path. Keyboard layout changes suppress implicit layer animation and idle tools survive repeated host callbacks. Unexpected host truncation cancels automatic edits for that word. Offline completion can also use a nearby-key prefix error without silently inserting the rest.

### 1.5.1 · Apostrophes and recovery
Common contractions resolve immediately, even on cold start. Space applies confident matches. A fixed-size proxy window rolling by exactly one character on our own insert gets a fresh ranking if the whole word, boundary, document ID and right context still match and the window has at least 20 characters. Unexpected truncation or cursor movement cancels the pending edit. Immediate Backspace restores the literal with its separator and offers alternatives. For negative contractions the third option expands the phrase. With learning enabled, undo suppresses future automatic changes to that spelling. Picking the correction again from the undo strip clears that rejection.

### 1.5.2 · Fast boundaries
Coalesce superseded typing predictions for five milliseconds and limit fuzzy prefix lookup to a first-letter bucket. Dropped doubles in a small set of common words get an immediate offline path even while the worker is busy. Literal insertion remains independent of ranking.

### 1.5.3 · Chat swipes
Swipe across the letters of a contraction without switching pages. The decoder aligns alphabetic paths before formatting apostrophes, including optional skipped L in modal contractions. Pinned spellings and learned rejections override apostrophe restoration. Sentence capitalization follows the keyboard preference and field. Chat abbreviations get a small boost on close paths. Tests use synthetic samples and a manually estimated trace from a reference recording.

## 1.5.4 (21) · typing continuity

Keep offline candidates visible while a host temporarily withholds or lags text. Applying a replacement still requires matching live context. Learned prefixes can offer longer words without overriding the literal. Feedback generators rearm on appearance, document changes and after two seconds of inactivity. Leaving the keyboard releases the glass plane, timers and queued touches. Pasteboard and material notifications dispatch UI work to the main thread.

For an unexpected fallback in an ordinary field, note the app and time and check Analytics Data for a GlassBoardKeyboard crash or a matching JetsamEvent. Only the process and termination reason are needed. No new telemetry is collected.

## 1.5.5 (22) · Selection rewrites and Space

Select a message, tap Enhance, Professional or Geeky, then choose Enable one-tap & send once. After that each tone tap requests a preview for the selection only. Replace selection remains explicit. Just once leaves the preference off. Turn off One-tap selection rewrites under AI Fix or remove the keyboard key. No automatic transmission from normal typing, selection changes, clipboard history or swipe repair. The free-tier disclosure and private text warning apply to every request.

Ordinary Space corrections stay offline. The decoder weighs adjacent thumb slips and preceding request words. A small set of rolled word endings also works during startup. Picking the literal or undoing protects it from automatic replacement. Existing pins, learned words and rejections are preserved.

## 1.5.6 (23) · Write

Place the cursor in a message body. Open the grid → Write, or choose Write a message in AI edits. Write can also occupy a custom toolbar slot. Type instructions into the strip. Tap the paperclip to paste, inspect or remove an optional plain-text message body. Omit personal information, credentials, URLs, codes and signatures. Review both fields by tapping the strip.

Write requires Full Access, the keyboard Gemini key and network. Tap Write and accept the one-time disclosure. Only the prompt and attached reference go to Gemini. The result is inserted directly into the active field, without deleting a selection or pressing Send. Review it there. Changes to the document, cursor or task cancel or invalidate the request. No background email access. The surrounding thread is unavailable unless you explicitly provide an excerpt. Removing the keyboard key resets consent.

## 1.5.7 (24) · Tap accuracy and candidate visibility

Use non-animated candidate titles during rapid typing. Limit learned offsets to the edges of letter keys and keep spaces distinct. Preserve a delayed edit while switching to punctuation. A small reviewed set of common slips can override automatic frequency counts, while pins and rejections still win. Hyphenated tails and approximate Indian place names offer manual choices. Offline ranking now includes more adverbs, adjacent row substitutions and joined negative modal phrases.

### Synapse Beta 50 (2.0.49 / build 50) — spatial length rescue and cold index
- Adds an independently trained, offline one-character omission/doubling confidence model for complete physical-contact traces. The raw spelling competes explicitly with ranked candidates; only the separately validated spatial lane is enabled. Text-only correction remains unchanged. Prior automatic choices, personal/rejected forms, source-labelled and protected inputs retain priority.
- Uses a lazy read-only aggregate language model (1,981,940 bytes), no new runtime vocabulary, no network or personal logging. Missing/invalid model and low memory fall back to B49 behaviour.
- Optimizes mapped cold vocabulary completion buckets and resource hashing without changing the index or decision order.
- Staged native full-path replay: 104 correct more on two independent generated 6,000-case spatial length stress sets, plus 19 on repeated older blind regression; across 64,972 selected replay rows no new wrong corrections, valid-literal rewrites, existing automatic decision changes, or boundary/visible mismatch. Synthetic contacts were assembled from real TSI source touches; this is not physical iPhone or calibrated stock Gboard parity. Actual TSI and remapped human IMK are unchanged by this length-only release.
- Local virtual Linux full boundary p95 229–234 µs on 16,899 rows, inference lane p95 374–393 µs; local process RSS is not iPhone extension RSS. Physical iPhone 14 Plus sign-off and matched Gboard calibration remain outstanding.

### Synapse Beta 51 (2.0.50 / build 51) — document-scoped touch delivery and learning acknowledgement
- Bind physical contact delivery to its host document and keyboard appearance, including queued reverse-lift taps, gestures, repeat-delete and trackpad timers. A fresh contact in a new document invalidates stale input; a cancellation from the prior document cannot stop a fresh repeat. No field text is read by the touch-down identity fence.
- Keep repeat-delete accounting on its originating finger. Overlapping backspaces disarm repeats without turning an already repeated touch into an extra deletion.
- Revalidate the host after swipe insertion and after an implicit inter-word gap so queued or subsequent literal actions cannot target an unintended document.
- Ordinary boundary learning and touch adaptation are now committed only after the same document acknowledges the exact resulting suffix. A single bounded delayed-echo retry expires on an intervening edit. No new word lists or ranking changes.
- Adds hosted proxy/ordering regressions for unannounced field changes, recycled touch identities, reverse lifts, overlapping delete, stale trackpad, interrupted learning, and swipe-to-tap handoff. This is not physical iPhone sign-off; the additional identity checks need on-device latency and Spotlight validation.

### Synapse Beta 52 (2.0.51 / build 52) — verified host edit acknowledgement
- Before each multi-character replacement deletion or insertion, require the same document, appearance, selection and right context, and an original or already-attempted shrinking left context (including bounded rolling-window echoes). A same-UUID cursor move no longer authorizes further destructive edits. The keyboard cannot roll back already executed host deletions if an app interrupts them. No change to native decoder or vocabulary.
- Combine an explicitly chosen replacement and its separator into one host insertion. Remember reviewed fixes, undo/rejection or swipe overrides only after the matching committed text is visible. Ordinary literal choice and implicit boundary acknowledgement remain supported.
- A swipe write is accepted only on the intended host context, with one short deferred acknowledgement barrier for a known old echo. Its already released and subsequently queued keys preserve order; a demonstrably unrelated same-UUID context invalidates stale input. An implicit swipe gap is checked before delivering the next literal, with support for legitimate delayed echoes.
- Adds hosted tests for same-UUID multi-delete interruption, acknowledged reviewed memory and undo, normal rolling/delayed context, same-UUID swipe/gap/queued literal mutation, and delayed swipe/gap ordering. Additional proxy context reads occur during destructive replacements; physical iPhone latency and Spotlight stability still require measurement.

### Synapse Beta 53 (2.0.52 / build 53) — delayed undo acknowledgement
- Beta 52 was withheld because the delayed-document undo regression failed two assertions in the existing immediate-boundary test. Keep its same-UUID edit guards, but retain a small bounded pending undo acknowledgement so a confirmed host echo can apply the user's rejection before the next literal. A callback or the next action can resolve the ack; an unrelated same-UUID context, intervening edit, field/presentation change or expired ticket discards it. No unverified memory.
- Adds positive no-callback delayed-undo and negative intervening-edit/same-UUID mutation regressions while retaining the original failing test unchanged. The native decoder, vocabulary, model and build workflow remain unchanged.

### Synapse Beta 54 (2.0.53 / build 54) — concurrent cold autocorrect ownership
- The background suggestion strip and immediate Space boundary can execute native ranking concurrently. Since B50, both could initialize the same lazy length-model shared pointer without synchronization; a two-reader cold-reload stress reproduced a B53 native segmentation fault. Retain an immutable owning model snapshot for the complete decision and synchronize only publication/invalidation, not ranking or host insertion.
- Memory trim and invalidation revoke old mapping epochs. Concurrent cold mapping of the same immutable file publishes a single owner; a losing temporary mapping is released. Missing/invalid assets remain fail-closed. No lexicon, model weights, correction thresholds or feature changes.
- Adds a 3,000-round two-reader native cold stress (6,000 decisions) plus 2,000 tap decisions during repeated model trim, and a hosted wrapper concurrency regression. No physical iPhone stability claim until the device test.

### Synapse Beta 55 (2.0.54 / build 55) — case-safe and independent mixed-seed correction
- Preserve explicit Shift/title or mixed-case literals on Space; automatic sentence capitalization follows the same contextual, contact-aware decision as the strip, rather than a separate long-title text-only lookup. Manual suggestions remain available.
- Separate the existing ordinary English conversational seed group from user-added/pinned entries. A built-in manual duplicate cannot count as independent competing evidence against its identical one-edit dictionary candidate; the unboosted dictionary leader must independently remain first against every other candidate. Roman Hindi/Telugu and proper/learned/rejected entries keep their conservative behavior. The strip no longer downgrades an independently confirmed ordinary seed repair just to offer the identical manual prefix.
- Exact mixed-profile native replay: 64,020 existing rows, three added correct repairs (including an actual remapped IMK error and an actual Aalto text omission), no new wrong changes, zero boundary/visible mismatches or new valid-literal rewrites. Fresh raw-disjoint synthetic contact-composite 2,547 rows: 15 additional correct repairs, no new wrong changes (147 ordinary-seed targets, 2,400 nonseed controls). An additional 756 previously unseen actual annotated Roman-Hindi literal observations (378 word types, text and synthetic contact paths) remain identical, including the existing 70 baseline incorrect automatic edits. The earlier all-seed research candidate was rejected for nine valid-literal regressions; the ordinary-source-group policy is the gated candidate. This is not physical iOS, stock Gboard calibration or an overall parity claim. No changes to lexicon, native model weights, swipe ranking or media assets.
- Added native seed/profile and hosted case/strip/Space regressions (including existing valid spellings, sentence-capital contacts, explicit case, and Roman/Urdu controls). Physical iPhone signoff remains outstanding.

### Synapse Beta 56 (2.0.55 / build 56) — GIF browsing and bounded media reliability
- Browse additional GIPHY search pages explicitly, eight results per page, without automatically fetching more or retaining previous pages. Incomplete or malformed provider rows do not break the whole search; a valid animation with no safe still rendition shows its title. Uses the user's own rate-limited API key, Full Access and PG provider rating. Online playback assets are not automatically saved. No API keys, subscriptions, telemetry or external provider calls during ordinary typing.
- Official "Powered By GIPHY" attribution artwork (approved static light/dark PNGs unchanged) accompanies online GIF browsing: https://developers.giphy.com/docs/api/quick-start-guide/ and https://media.giphy.com/giphy-attribution-marks.zip. Official attribution archive SHA-256 ac4fb51652539d691c6e2c861bbe123a1c9174b2b62be9e89f72b51b1de88155. User may explicitly capture locally owned/authorised GIFs, never background-save GIPHY media.
- Bound the complete GIF container (canvas, per-frame rectangle, number and total frame pixels, block lengths, and trailer) before placing compressed bytes on the pasteboard or saving them locally. No animation decompression in the native validator; 4 MB encoded cap and bounded still thumbnail metadata, low-memory guards, and cancellation checks on manual downloads. Saved GIF capture asks only for GIF representation and cannot fall back to unrelated text or a different image type. Lazy saved tiles release their still thumbnail when dismissed.
- Native validation includes valid real still/animated fixtures, truncated and oversized inputs, and 10,000 bounded parser buffers. Local ASan/UBSan diagnostic on 96 original generated GIFs, 3,651 incomplete prefixes and 50,000 bounded random buffers passed. Added hosted mocked-media, partial-response, paging, local capture/preview and attribution tests. Real GIPHY credentials/network, host GIF paste on physical iPhone and actual keyboard memory remain unverified. Typing engine/model/wordlists/swipe ranking unchanged: the exact 64,020-row native mixed-profile replay matched B55’s boundary output, strip decision and ranked top1 on every row, including all 5,098 clean controls. Rejected autocorrect experiments are not included.

### Synapse Beta 57 (2.0.56 / build 57) — fast, forgiving offline emoji search
- Beta 56 was withheld: native/device packaging succeeded but the hosted GIF preview regression rejected the release (`156 tests, 1 failure`). Require the actual HTTP Content-Type header for preview requests, rather than a possibly content-sniffed URLResponse MIME type. Keep the previous regression unchanged and add missing-header and parameterised/case-insensitive image-header controls.
- Preserve the existing Unicode 17 catalogue and all 3,953 entries; normalise punctuation, accents, case and width; index sparse base-emoji trigrams without changing exact result order. Search explicit skin-tone variants and exact pasted emoji as before. Support joined common phrases, long playful repeated vowels and a bounded one-edit/transposition fallback only when normal lookup fails. Added conversational English/Roman Hindi/Hinglish/Dakhani aliases, not typing-engine vocabulary. All search stays offline.
- The emoji drawer’s explicit Paste control is gated by Full Access; catalogue size/entries and cancellation are checked before publishing the drawer-owned index. No extension-global search cache, and no decoder, model, swipe or autocorrect changes.
- Local Python reference: 5,433 catalogue-derived exact queries indexed versus linear with zero ordering mismatches; no older result losses in the sampled queries. Targeted casual, punctuation, joined and misspelled queries passed. Actual Swift simulator, physical drawer memory/latency, rendering of OS-supported glyphs and GIF delivery are distinct tests and not claimed by this reference.

### Synapse Beta 58 (2.0.57 / build 58) — compact emoji search and local GIF management
- Store exact emoji trigram postings in sorted contiguous row-ID storage with bounded temporary pair construction; oversized index falls back to exact linear matching instead of dropping results. Pack fuzzy UTF-8 words in a single slab and restrict one-edit comparisons to the three possible byte lengths. No catalogue, aliases, lexical/typing engine, swipe ranking or model changes. Local Python reference compared 5,433 canonical exact queries, all 39,961 row IDs, 4.826 million one-edit classifications and 1,133 length-bucket fuzzy shortlists with zero differences; packed payload estimate only, not process RSS or iPhone timings.
- Explicit local GIF capture deduplicates identical new records using a local SHA-256 digest, verifies bytes, preserves pin/folder/ID and refreshes recapture age; remain compatible with prior records without a digest. Hold local GIF tiles to pin/remove, optionally show only pinned GIFs. Foreground automatic clipboard history now skips GIFs including their other advertised still renditions; no silent saving of provider media.
- Buffer streamed GIF/media requests in 8 KiB chunks with the same strict response caps and cancellation checks; explicitly cancel the URLSession task on rejected headers/oversized body/dismissal. Added mock unknown-length exact and over-cap transfer controls, GIF metadata/recapture and foreground capture policy tests. The provider API key, live network, actual host paste, and physical iPhone keyboard memory remain unverified, separate from mocked data.

### Synapse Beta 59 (2.0.58 / build 59) — physical practice and swipe model safety
- App-only local practice view under Typing → Playground, with the same 15 explicit raw-then-Space controls as the Android standalone calibration fixture. Fail closed if exact raw input was missed, another edit occurred before Space, the boundary is malformed or the attempt was interrupted. The user manually labels the selected keyboard and whether a separate copy exercise is tap, swipe or mixed. First three and 12/15 corrections only passes the synthetic practice controls; it is not verified Android identity, matched Gboard benchmarking, Spotlight or real physical sign-off.
- Twelve original English, Hinglish, Dakhani, CLI, symbol/emoji and casual copy prompts with first-to-last host text edit gross WPM, exact grapheme/word edit distances and aggregate-only explicit export. No text in exported reports, no background collection, storage or network. The main app owns the feature; it adds no code or data to the keyboard extension. User still needs genuine physical tests and a fresh sealed comparison after Android calibration.
- Swipe network rejects malformed/direct shapes and nonfinite/bounded inputs and corrupt copied or mapped tensor weights before inference; validates a conservative finite-arithmetic envelope once during model parsing and rejects nonfinite output, clearing invalid output. Swaps GRU output buffers instead of copying them and releases convolution/gate scratch before the later heads. Same model weights, math/order on valid inputs, no decoder ranking or lexicon changes. Native malformed model/input regression and strict sanitizer diagnostic required, with exact old/new logit and ranked-output comparison before release. Real iPhone memory/timing remain open.

### Synapse Beta 60 (2.0.59 / build 60) — corrected practice fixture build
- Beta 59 was withheld after the iPhoneOS compiler rejected an unescaped quote in a synthetic technical prompt. Use the original intended simple quoted code example with single quotes, preserving the exact practice protocol, native swipe hardening, tests and model resources; no native changes. Re-run the standard native, device and hosted gates before release.


### Synapse Beta 61 (2.0.60 / build 61) — native/host boundary resilience
- The 64-byte C ABI word buffer previously silently truncated a literal larger than 63 UTF-8 bytes; with some short multibyte strings it even split a code point. Validate every result in the returned ranked prefix before writing, never promote a lower-ranked automatic correction after dropping a malformed candidate, and decline invalid/oversized requests. Swift refuses embedded NUL before C conversion, retaining literal input rather than interpreting only the prefix.
- Exceptions cannot unwind across native calls into Swift. An operation encountering an exception permanently retires its engine instance (including partially changed personal state) so normal literal keyboard input can continue without native suggestions. Do not claim this handles OS jetsam or guarantees physical iPhone memory; existing host-side reviewed corrections are separate.
- Open copy/calibration practice invalidates unfinished attempts on interruption or scene inactivity; previously scored aggregates remain available. Added native allocation injection and UTF-8 bounds tests, hosted bridge and interruption tests. Exact 64,020-row native C ABI control replay (including 5,098 clean controls) compares ranked prefix, word, auto flags and IEEE scores; no candidate or typing model changed.


### Beta 62 — negative contraction and fast echo repair

An exact unpunctuated negative contraction now wins over fuzzy contractions and contextual alternatives in the native ranker. In particular, two auxiliary verbs with similar letters cannot be selected by unordered-map traversal ahead of an exact canonical spelling. Existing native literal/CLI, explicit rejection, personal vocabulary and disabled-autocorrection protections remain in place.

On the keyboard, implicit legacy usage counts no longer block an unambiguous exact negative contraction; pins and explicit rejection remain authoritative. Ambiguous standalone spellings with legitimate uses (such as cant and wont) retain their learned-count protection. No profile data is removed. When the host echoes the last letter late, a verified acknowledgement of Space can now commit the pending correction immediately (or on one main-loop retry); the existing full-suffix and shared-context check handles a rolling context window, without permitting an edit after a cursor, document or generation change.

Native regression covers 17 forms in 10 contexts plus protected/rejected/literal cases. Hosted-controller regression covers pre-existing learned counts, cold/warm paths, pins, rejection, CLI/compound tails, and rapid Space with delayed/rolling host echo. These are regression fixtures, not a new independent Gboard or physical-device result.


### Beta 63 — exact constrained swipe decoding and geometry work reduction

The existing constrained Viterbi beam now uses bounded packed prefixes, a per-gesture index cache capped at the same 1536 query decisions, and bounded survivor deduplication rather than allocating and linearly comparing strings at each frame. Beam widths, pruning, float score operations, expansion order, sort comparator and lexical validity checks are unchanged. Cache storage grows only with the number of observed unique prefixes, not vocabulary size. No cached gesture data persists. The geometric shortlist also computes each letter's nearest raw-gesture segment at most once per gesture, reuses the same resampled path length, and skips recomputing a location metric already calculated in the direct match. All existing model files and thresholds remain unchanged.

Native regression compares the exact pre-change constrained decoder with both 32/48 widths, cached and unmapped fallback modes, saturated ties, exact cutoff, repeated letters, 24-letter cap and 512-frame input bounds. Full ranked float scores, words and prefix query order must match. Full previous causal swipe replay includes subsequent history, every exported candidate score and route; tap replay must stay exact. These are native and hosted tests, not evidence of physical iPhone latency or a fresh matched Gboard accuracy result.


### Beta 64 — punctuation-safe thumb calibration and quick-period acknowledgement

Learned touch drift is applied only between genuine letter keys. Period and comma are rendered as character keys but are not letters; a strong vertical thumb offset could misroute an edge hit on Z/X/N/M to a punctuation key. Explicit period, comma, space and symbol key hits remain literal. No domain, file name, command or existing punctuation is automatically rewritten.

The double-Space gesture now uses the original contact-down interval carried through ordered release and pending swipe delivery, instead of measuring how quickly the queued actions happen to drain. Long holds do not count as short taps. Accessibility/direct actions retain their dispatch timing. A quick-period rewrite may only be armed when the previous space boundary has been acknowledged in the same context; a delayed host echo or same-document unrelated rewrite is not sufficient. Acknowledged corrected words still support deliberate quick-period entry. Timing is ephemeral and not persisted in statistics or learning.

New hosted regression checks learned edge hits at all three phone height presets, unchanged explicit punctuation and space, reverse release, delayed swipe delivery, long-held spaces, unacknowledged host echoes, unrelated context changes, contractions and deliberate filenames. Synthetic drift tests demonstrate the route defect, not the cause of an individual physical typing recording. Native ranking and model assets remain unchanged. Physical device validation is still required.


### Beta 65 — bounded personal learning and boundary intent consistency

Includes Beta 64's punctuation-safe letter drift and physical quick-period timing changes. Its two macOS runner attempts were cancelled before test execution, so Beta 64 was not a verified public release.

Automatic eviction from the 512-word learned frequency store now notifies the native engine. Previously an old personal entry could remain in the native dictionary for the rest of the keyboard session despite disappearing from persisted learning. Even explicit native removal left its accepted-count ranking boost behind. Removal now retires that boost; original mixed seeds are restored to seed status and a surviving casefolded personal spelling is reconciled from the persisted profile. The explicit rejection and reviewed swipe stores are bounded separately and not erased by implicit frequency eviction. Explicit user deletion still removes the relevant reviewed entries. Normal acknowledged learning performs word insertion and acceptance as one ordered native mutation rather than two.

Quick period now additionally disarms a whole consecutive Space streak after any unacknowledged boundary. A one-edit-late proxy can otherwise report an earlier Space as acknowledgement of the newest one. A new explicit input or document/cursor starts a new streak. A deliberate quick period is still available in acknowledged prose; URL, email, secure and explicit shell contexts preserve literal spaces. Existing explicit dots and filenames are untouched.

Warm mixed-language prefix suggestions and the immediate boundary share the same permission to reuse a confident native leader. Existing ordinary contextual pair targets are labelled, not added to the dictionary; for example native "metro statio" → "station" no longer becomes manual merely because the async strip arrives first. Roman, Telugu and fuzzy regional place suggestions retain manual treatment. No native model scores or vocabulary entries are changed.

Native regression reproduces the stale acceptance defect across 2,292 exact score/rank comparisons after learned entry removal and verifies complete equivalence to the pre-learning state, while retaining explicit rejection and restoring an ordinary seed. Day-zero C ABI tap replay 64,020 rows including 5,098 clean controls and causal swipe replay 1,589 earlier traces retain every word, score, flag, and route/history; previously opened regression fixtures, not a fresh matched Gboard test. Hosted regression covers bounded profile eviction, case variant survival, multi-space echo, literal fields and warm/fast policy. Physical testing remains required.


### Beta 66 — consistent learned ranking, safe settings restore, early boundary reuse

Personal ranking is now derived from the same bounded persisted observation count during both live learning and profile restoration. Previously an accepted OOV personal spelling could lose its native pin, and a long-lived engine's process-local acceptance counter could disagree with the restored profile's capped counter. A folded key deterministically prefers explicitly pinned casing, then higher observations, then stable spelling order. The native tap boost saturates at seven and swipe at four; saturated unchanged states do not enqueue repeated native mutations. Removal still clears the corresponding native acceptance, including implicit eviction, and explicit rejection remains separate. These fixes affect learned states, not day-zero model weights or dictionary data.

Settings/linked-style imports now validate and merge the existing local eight personal fields before publishing one settings update, preserving reviewed and pending word/swipe choices, words, pairs, pins, rejections and shortcuts. Explicit full Profile Import still replaces the receiving profile, as described in Settings. Appearance-only fallback preserves local personal fields when a separate shared learning snapshot is absent. Profiles and private shortcuts remain separate; this is not new cross-process sharing or a change to the privacy model.

A completed single-token suggestion now publishes its cache before the optional manual cross-space joined-word search. A fast Space consumes the exact width-three decision without an additional native lookup; a newer touch or pending profile change invalidates the ticket and suppresses any stale callback. The manual joined-word suggestion remains manual and can never become an automatic boundary replacement.

Native pinned OOV and live/restored score regressions compare exact words, IEEE scores and flags. Hosted regressions cover deterministic casefolded personal states, repeated live learning versus reconstructed engines, one-publication settings restore, preserved fallback fields, bounded imported pending choices, and Space/settings changes while a manual join is paused. Replays are previously opened regression fixtures, not a fresh calibrated Gboard comparison or physical iPhone latency claim.

### Beta 67 — bounded learned-word lookup and consistent rejected choices

Learned-word tap prefix lookup uses a single sorted index of stable custom-map entries grouped by initial byte. This avoids scanning every stored custom word for each compatible prefix. Short candidate edit distances are evaluated only within their existing explicit budgets, retaining the original accepted scores and transposition recurrence. Native regression verifies exact accepted IEEE scores and ranked outputs, including bounded 512-entry churn. Isolated CPU probes show improved typical and same-initial learned-profile latency; these are not physical iPhone latency or extension-memory measurements.

The live native rejection group now mirrors the persisted exact-case choices. Replacing one stored rejection retires its superseded target without removing other surviving case variants. Updating an existing entry at the 512-entry limit remains possible. Explicit review or undo clears the corresponding native group immediately, without resetting unrelated learned state, and cold correction, manual joins and swipe review respect the same folded keep decision. The replacement is one bounded, serialized native mutation; malformed inputs leave the existing group intact, and allocation failure retires the engine rather than exposing partly updated state.

Native tests reproduce six prior live/reload ranking mismatches, then cover exact rank/boundary comparisons, 512-variant replacement, 2,000 updates, malformed bridge buffers and injected allocation failures. Hosted tests cover full-capacity updates, case variants, reviewed corrections and cold/warm contractions. Existing day-zero models and dictionary are unchanged. Regression fixtures are not a fresh Gboard comparison; physical sign-off remains open.
