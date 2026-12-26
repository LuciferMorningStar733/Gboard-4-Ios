# Rapid-typing repair verification

Baseline: Synapse 2.0.13 build 14, commit `515a3808408337e4f9946fb21f104812395e6f23`.

## Changes

1. Rapid overlapping touches revoke a provisional glide. The 300 ms interval matches the existing burst boundary; a longer, already established deliberate glide may still complete. Once marked overlapping, later moves and third fingers cannot re-establish that touch as a glide. Tap order is retained. Opt-in diagnostics count prevented provisional glides without storing typed words or touch trajectories.
2. A tightly scoped native autocorrect exception recovers a very common six-or-more-letter word after exactly two horizontal neighbouring-key substitutions, even when the accidental keys were struck centrally. A matching opening, coherent touch geometry, high frequency and a clear score margin are required. A second same-length candidate inside the same edit budget vetoes the exception. Valid, personal, pinned and rejected literals retain their existing protection, as do short strings and arbitrary edits.
3. Percent is directly available on ?123. The underscore moves to the More page and remains available by holding percent. Delta remains available by holding underscore, and 5 has a percent hold. All original key identifiers, geometry and page counts are preserved; the only changed default tap actions are the two intentionally relabelled former underscore and delta slots. Existing custom mappings remain keyed to the same IDs. The new holds are visible and available via accessibility custom actions.

## Synthetic native measurements

These are regression comparisons, **not real phone typing accuracy**. Each case is one generated typo with known intended dictionary spelling, simulated at three contact positions (0%, 20%, 40% of the distance from the recorded wrong key centre toward the intended neighbour). All cases are from the checked-in seed dictionary; no private message text or recordings are used.

| Corpus | Distinct typos | Trials | Baseline correct / auto-applied | Candidate correct / auto-applied | Newly incorrect |
|---|---:|---:|---:|---:|---:|
| General double-adjacent | 149,835 | 449,505 | 158,245 / 161,171 | 158,250 / 161,176 | 0 |
| Fresh frequent-word holdout | 4,220 | 12,660 | 12,229 / 12,237 | 12,250 / 12,258 | 0 |

General corpus: sort the TSV by lowercase token, keep non-proper lowercase ASCII words of 6–14 letters, minimum listed frequency 1,500. Python Random seed 621; generate three trials per word with two distinct positions selected from index 2 to the end, replacing each by an immediate same-row neighbour. Exclude known literal results, repeated triples, and generated typo collisions with multiple intended words. The fresh holdout uses seed 3617, minimum listed frequency 12,000, 25 trials per retained word, and excludes any typo already in the first corpus. Candidate and baseline use identical inputs, same order and native engine geometry.

One initial candidate was rejected because it introduced a newly incorrect automatic repair for `inrerner`, which has two plausible same-length interpretations. The final competing-candidate veto leaves this manual while retaining the correct improvements. Existing errors are not claimed to be solved.

The focused native regression exercises valid literals, short terms, personal pinning and explicit rejection. Existing native tests remain in the normal suite. Swift syntax was parsed without error using tree-sitter; the Swift/XCTest suite and UIKit touch behavior require Xcode and the user's physical device. See PHYSICAL_TEST_CARD.md for the device acceptance procedure.
