# Synapse vs genuine Gboard — independent QA evidence (26 December 2026)

## What was actually tested

- Genuine Google-built Gboard package `com.google.android.inputmethod.latin`, **18.0.3.954559732-preload-x86_64**, versionCode **175940516**, from official stable Android 17 **37.2 revision 8** Google Play x86_64 emulator image. No Google login, no unofficial APK, no paid runner, no user-private text. This is the latest official stable image available in the verified SDK listing; not a claim that the preload is the latest Play Store retail update on every device.
- Default **English (US) QWERTY** is the control. Each independent corpus used a newly created no-snapshot AVD. Offline field tests disabled personalisation via `NO_PERSONALIZED_LEARNING`; the separate learning experiment deliberately enabled local learning.
- Token correction rows programmatically seeded the test field prefix (as Synapse's paired harness does), then typed **each raw character and boundary using actual Android on-screen touch coordinates**, and measured field text before/after the boundary. Never used `adb input text` for test material (only for settings navigation).
- Timed plain passage tests used device-local Android InputManager **MotionEvent DOWN/UP** events with exact shared off-centre normalized offsets, 22 ms target touch hold and nominal five-interval cycle 60/70/110/180/247 ms (mean 133.4 ms, nominal 89.955 WPM by five-character standard). Actual down timestamps, final host text and observed field-change telemetry recorded. Mode/shift/long-press overhead reported separately for mixed passages.
- Synapse native and hosted iOS controller tests are useful engineering tests; they are **not equivalent to trusted real-OS touch delivery on a physical iPhone**. iOS Settings/XCUITest automation had blockers. No physical tap-to-glyph latency, device crash rate or global Gboard parity claim.

## Exact correction, protection and independent holdouts

| Independent corpus | Gboard stock actual Android centered taps | Synapse paired centered/controller (where available) |
|---|---|---|
| Fixed 45 token cases | 36/45 exact; 26/28 required; all 45 raw verified | Beta15 28/28 required; literal 60/60 in controller fixture |
| Unseen #2, 70 tokens | 62/70 exact; 51/54 required (20/23 clear corrections, 31/31 protected); no wrong auto | Beta15/Beta16 centered 62/70 exact, 52/54 required (21/23 clear), 31/31 protected; no wrong auto. Direct callback 64/70. |
| Orthographic #6, 99 tokens | **77/99** exact; **76/92** required (38/54 clear corrections, 16 withheld, 0 wrong, 38/38 protected); 1/7 ambiguous exact | Frozen hosted orthographic candidate observed at 65/99 exact; 63/92 required (26/54 clear, 27 withheld, 1 wrong, 37/38 protected); 2/7 exploratory. Later candidate revisions require new held-out validation. |
| Final unseen #7, 30 tokens | **25/30 exact**, 23/27 required (14/18 clear, 4 withheld, 0 wrong, 9/9 protected), 2/3 exploratory | Separately tested on frozen revised candidate; consult its CI evidence. |
| Protection #8, 88 tokens (verified correction-on control) | **84/88 exact**, 81/85 required (17/20 clear, 3 withheld, 0 wrong clear, **64/65 protected**, 3/3 exploratory). Valid UK word oestrogen wrongly pluralised to oestrogens. Actual switch already ON and 3/3 positive controls. | Fresh protection-only candidate tested separately; consult its CI evidence. |

Evidence:
- [Fixed stock Gboard 18.0.3 run](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51924761970)
- [Unseen #2 actual Android](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51926219426) / [Synapse paired #2](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51924384235)
- [Orthographic #6 actual Android](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51930753941) / [immutable #6 synthetic corpus](https://github.com/LuciferMorningStar733/Gboard-4-Ios/blob/qa/independent-orthographic-holdout6/QA/Gboard/orthographic-holdout6.json)
- [Final #7 stock actual Android](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51932268214) / [immutable #7 corpus](https://github.com/LuciferMorningStar733/Gboard-4-Ios/blob/qa/independent-final-holdout7/QA/Gboard/final-holdout7.json)

A target being withheld is not the same as an incorrect automatic replacement. Ambiguous US/UK or grammatical alternatives are exploratory. Gboard's contextual full passage output differs from prefix-seeded isolated token output.

### Local language profile check

English (India) QWERTY was **actually selected and verified** via public active subtype `en_IN en-IN` on the same official stock image offline. Same #2 all 70 raw verified: 52/70 exact, 42/54 required (11/23 clear corrections, 12 withheld, 31/31 protected, 0 wrong), 10/16 exploratory. Offline India profile was more conservative than US control here; a fully online/downloaded language model was not verified. [English India CI evidence](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51930223924).

The exact first-party Hindi (India) UI `हिन्दी (भारत)` offered `abc → हिन्दी` transliteration, native Devanagari and handwriting, with multilingual English-US suggestions. A distinct Indian Hindi **Latin-output** layout was not available/verified offline, so a Latin expected corpus was not scored against that different script. [Strict locale check](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51930152248). An earlier accidental Fiji Hindi selection was explicitly discarded — it is not Indian Hindi.

## Actual off-centre typing at approximately 90 WPM

### Independent #4

- Genuine default Gboard plain literal L1–L4: **4/4 exact at 90.14 WPM actual aggregate**, per row 91.02, 90.22, 89.96, 89.39. All touch events injected. Autocorrection/capitalisation disabled via actual settings, verified by `thats i ` unchanged. Interval median 110 ms, p95 248 ms, min 35/max 275 ms.
- All 413 characters had observable matching Android host field-prefix updates. Field-update stream elapsed only +18/+38/+39/+56 ms beyond touch-down stream over ~13.3–13.8 seconds. This is **relative backlog drift**, not absolute visual latency.
- Genuine plain correction C1–C6/C8: **89.90 WPM actual**, 3/7 exact whole passages, 2/6 required; C2/C6/C8 exact, withheld receipt/separate/noticeable variants and default lowercase i→I. Mixed C7 excluded from this plain lane.
- Gboard mixed-symbol UI lane separately completed all eight literals exactly, including ₹/%/uppercase/email; aggregate 59.23 WPM over all eight with 59 extra mode/shift taps. Stock mixed correction C7 at lower pace selected “confirmation message” rather than intended “confirm message” (plausible alternative, not a harmful correction). Earlier UIAutomation fixture delivered only ~55–73 WPM; this was measured harness overhead, not Gboard's speed ceiling. Direct MotionEvent lane overcame it.
- Synapse matched #4 hosted paced controller: aggregate 87.58 WPM including modifiers, plain ~89.7–91.7, mixed 76–84; 8/8 literal, 5/8 correction passages, 5/7 required, zero geometry misses/wrong protected. Separate 309-char overlap replay 91.12 WPM with 62 reversed lifts, 3/3 exact. **Controller delivery, not iOS OS/hardware timing.**

[Actual Gboard direct 90 WPM](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51929671949) / [Gboard mixed and settings verification](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51928680099) / [Synapse paired paced controller](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51927402920) / [immutable #4 offsets and passages](https://github.com/LuciferMorningStar733/Gboard-4-Ios/blob/qa/independent-speed-holdout4/QA/Gboard/speed-holdout4.json).

### Independent #7 (new passages, not repeated #4)

- Actual Gboard plain L1/L2: **2/2 exact at 90.16 WPM aggregate**, all real off-centre events injected, correction/capitalisation disabled verified.
- Actual Gboard plain C1/C2: **0/2 entire corrected passages exact at 90.01 WPM**, all real events injected. One intended typo corrected (`verfiy`), remaining five intended typos withheld, no wrong replacements in these phrases.
- Actual mixed literal L3: **1/1 exact at 38.14 WPM** including ₹/%, upper-case model and electrical symbols, 27 extra mode/shift taps.
- Actual mixed correction C3: **1/1 exact at 51.55 WPM**, 10 extra taps, both intended spelling corrections and protected unfamiliar text/email preserved.

[Actual paired #7](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51932268214). Extremely small passage samples; no global claim of superior autocorrection.

## Real stock gestures vs synthetic Synapse decoder paths

- Adaptive timing lane used identical 32-word old and 32-word unseen target sets, 120ms per letter bounded 250–1800ms, interpolated shape and genuine Android touch down/moves/up. Both actual Gboard warm calibrations passed. All 32/32 injected/timing-valid in each. Old: 12/32 top1 case-insensitive, 1 empty, 19 nonmatching; new: 19/32 top1, 0 empty, 13 nonmatching. Synapse frozen native decoder on exact same synthetic paths/timing returned 31/32 top1 each. **Different delivery layers**, not broad Gboard swipe inferiority. Default en-US stock, unfamiliar Hinglish/slang/short word paths and synthetic geometry materially affect results.
- Earlier fixed 700/1100ms synchronous move runs had timing exclusions and short two-letter slow paths occasionally triggered long-press digits/accents; do not conflate these with a robust gesture recogniser score. Adaptive lane is preferred.
- [Actual adaptive Gboard run](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51926662697) / [fixed-duration warm gesture evidence](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51924770780).

## Learning and undo

Fresh Gboard control withheld both synthetic learned-word typos; separate fresh local-learning-enabled profile explicitly accepted each of `quorvix` and `malnora` three times via visible suggestion selection. Actual suggestion strip screenshots after reset/refocus showed `quor | quorvix | quorum` and `maln | malnora | man`, both learned words central completion. Post-training `quorvux` autocorrected to `quorvix`, `malmora` stayed literal. A backspace trial was inconclusive because its initial `recieve` wasn't autocorrected. No claim of durable process-death persistence. [Gboard learning run](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51925685018).

Synapse separate hosted persisted-controller learning verified both words as top manual suggestions after literal accepts; two explicit selections of typo-to-word mapping approved persistent automatic correction, backspace undo persisted rejection, subsequent raw retained. This is a deliberately different, more conservative explicit-learning protocol. [Synapse persistent learning](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51926781738).

## Unicode, Indian-market keys and practical usability

- Gboard #3 actual UI: 22/22 supported exact, all 16/16 required; verified curly single/double quotes, Indian rupee, %, accented café/résumé/naïve/jalapeño, brackets and international currencies. Correction-off control passed. Four optional rows were untested by that harness, not known absent. [Unicode control](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51927561032).
- #7 25/26 tested exact of 30 initial rows; #5 9/9 tested exact of 18 initial rows. Supplemental actual physical popup probe later emitted **±** from long-press plus and **…** from long-press period on symbols page; 🙂 visibly present in Smileys grid. Targeted recovery of only the previously uncovered/one transition-mismatch rows completed **14/14 actual exact** (± and … via actual long-press, 🙂 via actual Smileys grid tap and repeated insertion). Combined #5 = 18/18 eventually verified exact, all 15 mandatory +3 actual emoji rows; #7 = 30/30 eventually exact, all 29 mandatory +1 emoji. The first-pass backslash transition miss is preserved as a miss and separately successfully retried, not erased. Recovery symbol-heavy pace26.0 WPM with 87 extra mode/shift taps. [Extended symbol evidence](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51932416037) / [targeted recovery](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51933670052).
- Gboard has ₹ as a currency long-press alternative and % on secondary symbols; actual mixed UI incurs mode/hold overhead. Synapse's primary Indian quote-oriented symbol placement is a useful product differentiator, provided literal/geometry safety stays verified.

## Evidence-based engineering recommendations

1. **Protect valid literal vocabulary separately from frequency ranking.** Orthographic #6 exposed candidate changing valid missing singular `receivable` to plural `receivables`; comprehensive legally compatible lexical validation, canonicalised spelling/case and narrow morphology protection are safer than wholesale edit-distance threshold relaxation. Verify rare names, UK spelling, technical tokens, URLs/identifiers and slang.
2. **Prefer conservative, independently corroborated orthographic corrections.** Several long one-vowel errors had the same correct top spelling/spatial candidate but fell below auto threshold. Improve top manual suggestions first; auto-apply only if literal invalidity, strictly unique lexical nearest candidate, margin, context/attestation and safety benchmarks agree. Ambiguous `visability`→`viability` rather than intended visibility demonstrates why abstention matters. Never hard-code held-out words.
3. **Real context and learning.** Compare isolated-prefix vs actual continuously typed passages, and distinguish explicit user correction mappings, accepted words and rejected auto edits. Gboard sometimes corrects contextual words it withheld in isolated trials.
4. **Touch path.** Keep exact raw preservation, measure achieved—not programmed—WPM with real off-centre input, separate text-field callback latency from physical display latency. The earlier simulated UI harness itself imposed major overhead. Real iPhone physical typing remains the acceptance gate for latency and crashes.
5. **Gesture and language.** Synthetic native decoder wins alone do not establish real-world superiority. Android default US, independently verified offline India, and no separately verified Latin Hindi must be reported distinctly. Test real user traces and the actual custom iOS keyboard path when possible.

## Independent #8 — protected rare vocabulary and speed, positive-control verified

- [Immutable #8 corpus](https://github.com/LuciferMorningStar733/Gboard-4-Ios/blob/qa/independent-protection-holdout8/QA/Gboard/protection-holdout8.json): 88 token rows (65 protected, multiple valid UK/US uncommon/technical/medical words independently chosen, fictional surname-like tokens, protected identifiers/slang; 20 ordinary typos, 3 exploratory), four fresh off-centre passages.
- [Valid word benchmark](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51935495942): explicitly inspected nested Gboard actual auto-correction switch **true→true**, no setting modification; three positive typo controls (mesage/setings/corection) all exact. Raw88/88 verified; 84/88 exact overall, 81/85 required, **17/20 clear corrections**, 3 withheld, no wrong clear substitution; 64/65 protected, one real false plural (oestrogen→oestrogens); 3/3 exploratory.
- [Valid literal speed](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51934333005): correction/caps-off control verified; plain rare technical prose 1/1 exact at **90.67 WPM actual**, mixed unfamiliar surname/₹/%/identifier/email 1/1 exact at44.81 WPM, 16 extra mode/shift taps.
- [Valid correction speed](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51936000984): actual nested switch true→true, positive controls3/3. Plain target 1/1 exact at **89.54 WPM actual**, all 3 intended typos corrected; mixed 1/1 exact at46.83 WPM, both intended corrections, protected Hinglish/id/₹ preserved with four extra mode taps.
- The initial #8 correction-mode run observed all typed raw tokens unchanged despite field auto-correct flag; it lacked an explicit actual switch/positive-control check and was **not used as representative recall**. Controlled re-run fixed this validity issue without modifying the stock switch. Keep initial observation as evidence of profile/model readiness variability, not a claim that Gboard failed all typos. Future correction benchmarks should always require actual mode plus positive controls before scoring.

All benchmark scripts and evidence are confined to QA-only branches. No release, stable or backup branch modifications were required by this Gboard comparison.
