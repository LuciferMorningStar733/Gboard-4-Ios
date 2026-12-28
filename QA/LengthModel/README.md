# Beta 50 spatial-only length rescue

Frozen model selection used participant/raw-disjoint FIT/DEV only, with an explicit raw-preserve choice and independent hard-valid controls. The text path did not satisfy the strict no-wrong test and remains disabled. Existing B49 automatic decisions and protected, rejected, pinned and source-covered forms have precedence. This model is entirely numeric (fixed neural-weight vector and aggregate character-count table); no exact input vocabulary or runtime data collection.

- Frozen internal model SHA-256 `a18c34405b657e27ed70d3ce07571da30e0d9d9b010e50926c94cd1b512a17ee`.
- Aggregate language state SHA-256 `b65830e891274c4878b0b1ceaa9392765c6a17575bf7b9984f601e38a5c61cf9`.
- Packaged read-only count asset SHA-256 `060eab8fb65567993c0d8ef7e39bc041f19113389441132952f370ddd27519fe`, 1,981,940 bytes.
- Language counts and training provenance: Shared/Length-Model-NOTICE.md. Pre-existing ranked dictionary provenance caveat in ATTRIBUTION.md remains unchanged.

## Verified local engineering evidence (not final Gboard or iPhone sign-off)
- Two independently generated 6,000-case raw-pattern-disjoint omission/doubling sets: B49 4,156→4,212 (+56) and 4,131→4,179 (+48), zero newly incorrect repairs. Contacts composed from observed TSI touch coordinates; second set uses fast recorded source contacts. These are synthetic word-level composites, not measured iPhone WPM.
- Paired text-only test remained unchanged by the release (B49 2,959/6,000). The more aggressive experimental text branch is not packaged as an enabled behavior.
- 64,972 selected full staged-engine replay rows: 123 additional correct repairs (104 new generated, 19 repeated older blind), zero new incorrect repairs, zero new valid-literal rewrites, zero changes to previously committed B49 results, zero boundary/visible decision divergences. Includes 5,098 clean tokens, independent English/Roman hard controls, prior actual TSI and IMK remapped and blind regressions. Physical IMK and TSI input scores unchanged by this release. No claims of stock Gboard parity.
- Native numerical replay of the aggregate inference (including withheld text path diagnostic only): 6,151 groups and 1,497,358 feature values, zero feature or decision mismatches against Python, maximum absolute probability error 1.11e−15.
- Isolated local Linux virtual boundary p95 229–234 us for 16,899 rows; model invocation lane p95 374–393 us. Whole test process peak RSS ~25 MiB vs ~23 MiB baseline, not an iOS extension measurement.
- Separate mapped cold-start optimization, paired local release-candidate harness: B49 process create/destroy median 37–39 ms vs staged 9–10 ms; p95 46–52 ms vs 10–16 ms. Not physical device proof.
- Native all suites, CLI/literal protection, canonical width, rejection/pin, trim/reload, disabled correction, absent/corrupt model fail-closed and reference index validation ran successfully locally. Hosted simulator and actual device validation remain independently required. The public release is conditional on CI.

Test entry points: Tests/length_rescue.cpp, GlassBoardTests/SpatialLengthRescueTests.swift, Tests/run.sh. The model asset is extension-only; Tests/verify.py validates its hash during the device archive.
