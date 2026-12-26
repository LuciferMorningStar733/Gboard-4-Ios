# Synapse Beta 26: verified unique technical spelling recovery

306 strict Codespell one-to-one exact source pairs whose targets are
independently source-attested technical words absent from ranked vocabulary,
unique among full lexical neighbours by one edit or adjacent transposition.
No new ranking vocabulary or forced ambiguous choices. Recovery only runs
when existing ranked/manual search found no result. No-contact suggests
manually; contact auto requires same sole full-width spelling candidate.
Existing flags, known words, exact attested literals, learned and pinned
forms, rejected choices, source/dialect exclusions retain precedence.
Pinned data licenced and attributed; deterministic generation, offline.

## Verification
- Exact candidate `75e40c2250b5d1dcf03b55120468cb0ab509ab68`,
  tree `50b9be57bb85ecd02be03418f16690af69de8fa1`, independent #17
  frozen after candidate. Current release source is the same runtime,
  sequential on verified Beta25 with permanent regressions/version metadata.
- Matched native #17 198→199/284 exact, mandatory184→185/264,
  clear75→76/150, protected109/114 unchanged, mandated wrong6 unchanged.
  New independent derefernece→dereference. Prior #15 +2, all other
  fixed suites,22,978 ordinary and18,572 other negative rows unchanged.
  Source-covered306 pairs 0→201 exact automatic, zero wrong; not heldout
  accuracy. Contact/no-contact max1/3, learned/pin, rejection fail-first
  tested; source-specific fallback appears only with strict evidence.
- Actual hosted candidate 8/8 tests green:
  https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51971652093.
  Fixed #15 actual prior narrow dialect candidate248→250/279, required
  229→231/259, precisely mutlicast→multicast and preprocesor→preprocessor;
  no other change/new wrong/withheld. Hosted #17 actual201/284, required
  186/264, protected110/114, clear76/150, required wrong6. Independent
  derefernece correct in hosted contact. Technical40/110, ordinary36/40
  exact. Difficult technical recall remains a genuine weakness.
- #17 actual hosted callback pace771 chars aggregate85.18 WPM including
  symbol/mode overhead,2/2 literal exact, 0/2 whole correction passages
  exact, no geometry misses. 31 reversed-lift pairs229 chars, literal
  exact and one withheld technical typo in second correction passage.
  20 rapid swipes16/20 decoded exact, suffix20/20, no geometry misses.
- #17 matched hosted baseline was cancelled while queued before execution;
  no paired hosted #17 improvement is claimed. The prior fixed #15 real
  controller fixture was executed on both builds. Gboard #17 calibration
  failed known positive control twice, no score; no substitute or retry.
- All eight native release binaries plus permanent source examples,
  no-contact/manual, pin/rejection regressions. Physical iPhone latency,
  raw OS touch sensing, and universal spelling accuracy remain unverified.
