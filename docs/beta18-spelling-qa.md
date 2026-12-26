# Synapse Beta 18: narrow spelling-only correction

Long single-vowel mistakes across distant keys are not necessarily motor slips. An automatic repair is allowed only for an otherwise-unrecognised 8–12 letter token, one interior vowel substitution, a nonproper known target, no competing same-length edit, and an independent no-contact search at the same three-candidate breadth that automatically selects that exact target. Valid words, personal pins and explicit rejections remain protected. Genuine competing alternatives remain suggestions rather than forced replacements. No generic confidence thresholds, gesture routes, dictionary weights, network settings or symbol changes.

## Verification

- Complete native suite, including fail-first contextual far-vowel repair and protection regression, passed. Independent 2,198 far-vowel error rows: 234 to 275 correct automatic repairs, 30 existing wrong unchanged; 745 valid clean, 3 valid alternatives, 44 pinned and 44 rejected checks unchanged. Source data is synthetic and independent from personal messages.
- [Initial hosted #6 matrix](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51931187025) validated the first isolated candidate. The frozen production-breadth revision produced identical outputs on all 2,198 native rows.
- [Final exact candidate hosted #8 job](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51934857484) (job 160572005805) passed 8 hosted tests. Retained #6: actual contact 65/99 exact, 63/92 required, two existing wrongs unchanged; compared with Beta17 baseline 63/99 and 61/92. Retained #7: 29/29 required literals, 26/30 contact correction outcomes, 25/27 required, no wrong auto. The #7 single candidate job was twice cancelled while queued with zero steps; the newer exact-candidate #8 job repeats its literal/correction cases and adds four fresh paced tests.
- Fresh #8: all four paced passages exact, all physical key selections match designed raw text, no geometry misses. Plain literal 91.38 WPM and corrected 90.22 WPM; mixed symbols literal 80.86 WPM and corrected 86.24 WPM including modifier overhead. Twenty-one reversed-lift overlap pairs exact at 91.40 WPM. These are hosted simulator controller callbacks with seeded off-centre contacts, not physical touchscreen measurements.
- Additional protection-only vocabulary research is separate and is NOT included in Beta18.

Prior immutable Beta17 asset remains the rollback; no stable/master changes.
