# Synapse Beta 16 conservative correction and fallback QA

Candidate scope: protect legitimate dictionary words against context-only automatic rewrites; multiple equally strong adjacent swaps remain literal with explicit alternatives; veto ambiguous deletions/first-letter or uncommon substitutions when another plausible word accounts for all typed letters through an omitted interior letter. Strong existing swipe, ordinary typos, and user pin/rejection paths remain unchanged. In the missing-index runtime, the C bridge marks native suggestions manual-only; the existing reviewed Swift cold rules remain available.

## Evidence before publishing

The exact Beta 15 production index (88,468 words, 7,846,848 bytes) was independently regenerated and matched the actual downloaded IPA index SHA-256 274f89d9019eb26408ba7230e240dde5e044fd825aee9685b2df1970c197e5b1. Full-resource and missing-index tests were kept separate. Native fail-first test failed on Beta 15; candidate passes the regression.

- Exact Beta 15 full-index hosted custom QA: [run 51919949882](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51919949882).
- Missing-index reproduction (not normal released behavior): [run 51919541624](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51919541624); missing-index dictionary wrongly auto-rewrote valid literals such as form/then.
- Candidate hosted QA: [run 51922394871](https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51922394871), four tests passed. 60/60 synthetic literal phrases, 865 coordinate-resolved keys, 28/28 required corrective/protected cases in both direct and centered-contact conditions, 80 ordered overlapping tap deliveries, 9 Unicode host-text grapheme deletions, and mapped/missing-index wrapper tests. Four formerly wrong automatic edits became manual choices/unchanged literals in ambiguous cases. Exploratory exact target count was unchanged (37/45 no-contact, 36/45 centered).
- Native full suite passed. Core benchmark correctly automatic 39/40 → 39/39 (correct count unchanged), development stress precision 235/240 → 235/236, disjoint validation 849/856 → 848/853, 0/343 clean false edits unchanged. 595 two-error trials remain 525/534 automatic precision. This is a measured precision/coverage tradeoff, not a promise of perfect correction.

## Independent holdout

The optional Tests/ambiguity_holdout.cpp program chooses words deterministically by hash from separate frequency strata, creates omission, insertion, transposition and neighbor substitutions, and emits TSV. After deduplicating identical generated (class, expected, raw) rows, the high-frequency and lower-frequency samples are disjoint. Exact same inputs in both versions.

| Sample | Corrupted trials | Beta 15 correct / wrong auto | Candidate correct / wrong auto |
|---|---:|---:|---:|
| frequent words | 8,013 | 6,227 / 46 | 6,222 / 42 |
| other ordinary dictionary words | 14,007 | 7,132 / 190 | 7,114 / 150 |
| combined | 22,020 | 13,359 / 236 | 13,336 / 192 |

44 wrong automatic edits prevented at the cost of withholding 23 correct automatic guesses. All 1,916 clean literals unaffected. A withheld correction remains available as a candidate where the ranker can offer it. The frequent-word coverage changes only genuinely ambiguous high-frequency adjacent swaps; the lower-frequency holdout is broader and catches the risk of choosing a misleading high-frequency alternative. One known unresolved example is huse→use: broader suppression harmed coverage, so no word-specific hack was added. Some ambiguous mixed-language or missing-space inputs retain the literal instead of forcing a guess.

This tests injected input and simulator controller behavior, not physical finger-to-glyph timing, human swipe geometry, or hardware haptics.
