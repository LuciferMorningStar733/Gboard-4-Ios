# Synapse Beta 25: exact British and US dialect spelling preservation

Adds 2,418 exact words occurring in only one of the official SCOWL British
or US wordlists, absent from prior ranked, attested and curated vocabulary
and explicit typo exclusions. Strict offline protection only, no automatic
new correction, no candidate/ranking changes, no user data. Both spellings
are accepted as valid rather than forcibly normalising one to the other.
The pinned source lists, licence and deterministic builder are documented.

## Verification
- Frozen product candidate `5871c399f4018d359de0c499ace100707806d1ff`,
  tree `3b64d7243f28b860b6e31e3d4606af4504ebc604`. Independent #16 corpus
  frozen after candidate.
- Matched native #16 exact226→228/278, mandatory209→211/260,
  protected183→185/198, required wrong17→15. #13 +1, #15 +2,
  independent newer WordNet +1. 22,978 ordinary clean/mutation and
  18,000 unknown/geographic/Roman Hindi rows unchanged. Source-covered
  1,911→2,418 preserved (507 avoided rewrites, not independent accuracy).
- Actual hosted candidate lane 8/8 tests green, correct shipped dictionary
  hash, exact #15 fixed247→248/279 vs prior Beta24 hosted baseline
  (containerisation retained, all other contact outcomes unchanged).
  #16 exact228/278, required211/260, protected184/198, clear27/62,
  accepted alternate savoury→savory brings clear28/62, total229/278.
  806 paced callback chars aggregate86.04WPM,2/2 literal passages exact,
  correction passages not wholly exact, zero geometry misses. Cold 6/6.
  #16 difficult rapid swipe8/22 top1 (8/16 mandatory; exploratory0/6),
  all22 tap suffixes recorded, geometry0. Repeated/collinear alternative
  spellings cannot be determined from path alone; this release does not
  alter swipe decoder.
- Stock Gboard #16 actual Android normal-editor 245/278 exact, required
  229/260, protected192/198, clear37/62 exact and43/62 accepted with
  predeclared valid dialect variant. Different harnesses; not physical
  iPhone parity. Real correction-recall/technical/roman language gap remains.
- Hosted run: https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51969284597
- Native all eight release tests passed, permanent dialect regression
  additions validated. No new automatic corrections; reviewed user
  mappings and rejections retain precedence.

## Hosted comparison limitation
Candidate host passed. Its matched #16 hosted baseline did not execute:
the first baseline runner failed to launch the test application
(FrontBoard unknown application), and the single retry was cancelled
while queued. No paired hosted #16 improvement is claimed; the
before/after independent #16 result is from matched native contact replay.
The actual fixed #15 before/after comparison is from the previously
verified Beta24 hosted run and the new candidate host, with the same
fixture, settings, actual dictionary index and contact seed.
