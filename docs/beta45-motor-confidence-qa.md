# B45 candidate — numeric-only dual motor slip confidence and boundary efficiency

B44 shipped independently as 2.0.43 build 44, 120/120 hosted tests. This milestone preserves every already accepted correction and adds no spelling entry, source typo pair or word list.

* A development-only numeric model uses 15 mechanical, actual contact geometry, rank and context features. 3,347 eligible training rows (independent synthetic fit, older synthetic development, and public real-aligned TSI development). Selection on new independent validation, not sealed rows. The broad model had 210 new correct responses on first sealed synthetic typo set but one new false edit on the valid lowercase out-of-vocabulary stress lane, so it was rejected without release. No first-sealed row was used to train new weights or select a term. The narrower hypothesis requires two adjacent-key substitutions, both with physical offset delta <=0.45, a normal ranked non-proper candidate, baseline abstention, and the existing untouched learned/pin/rejection/original-text guards. The classifier is numeric only and has no words or target-specific constants.
* New second frozen test (SHA256 `d7838016ed43b477058199a80c9772d4cd34ce1c76a446997f504353b70f221c`) has 15,977 independently generated motor-error cases and 1,500 previously unattested valid lowercase dictionary controls. 38 new correct motor decisions, 0 original correct losses, 0 new wrong decisions, canonical full and boundary identical. Of the 38, 37 are new raw error/geometry variations for familiar dictionary target words, one has an entirely unseen target spelling. All raw inputs disjoint from earlier development/holdout and no source-covered typo mappings. Existing valid OOV controls 1,171/1,500 correct both before and after; the 329 inherited false edits are disclosed, not solved by this milestone. The separate 5,098 clean/tech/slang controls 5,098/5,098 both. The broader real TSI held replay showed no new gain from the unrestricted model; do not claim physical-thumb proof from synthetic motor trials.
* Dense candidate IDs use a lazy local bitset to avoid hash-node allocations, and exact physical contact distances are cached per letter for that call. These are designed to preserve candidate-set membership and exact float calculations. The frozen second and clean corpus decision records were identical across the strict, optimized and dense candidate implementations (17,477/17,477 and 5,098/5,098). No device performance guarantee; the actual native p95 target remains a hard open gate. Benchmark variance must not be confused with physical iPhone latency or extension RSS.
* Synthetic direct gesture and correction tests do not establish Gboard parity. Genuine stock Android Gboard control runs #40–43 failed strict calibration; no new matched score. Do not lower the gate. Actual iPhone 14 Plus hardware remains untested. The expanded emoji/GIF library and full careless-swipe requirements remain in scope.

See `QA/MotorConfidence` for reproducible numerical source scripts and data provenance.

## Final native gate and timing

The eight native suite binaries passed (`Tests/run.sh` exit 0), including three newly added **development** two-slip examples with canonical boundary equality, disabled correction, learned/pinned literal protection and rejection. Existing clean, native stress, swipe and C ABI checks passed. The source formatting-only warning was corrected without semantic change; macos-15 hosted tests and publisher verification are still mandatory.

Controlled alternating boundary-only measurements on the full 17,477-case second sealed set, warmed with 128 calls, on the same cloud host:

| Lane | p50 thread CPU (µs) | p95 thread CPU (µs) | p95 wall (µs) |
|---|---:|---:|---:|
| B44, pass 1 | 113.0 | 1260.9 | 1279.7 |
| B45, pass 1 | 93.2 | 738.3 | 742.8 |
| B45, pass 2 | 100.3 | 893.9 | 910.2 |
| B44, pass 2 | 103.6 | 1166.9 | 1178.3 |

Clean 5,098-case alternating CPU p95 B44 101.6/111.0 µs; B45 105.5/105.3 µs, all accepted=0. Fixed every-eighth-row sample from the same sealed set: B44 CPU p95 405.3/355.6µs; B45 345.6/333.8µs. Full difficult corpus remains above the <=600µs hard target, so do not claim the final latency gate passed. Earlier parallel-load runs varied significantly and are not treated as performance proof. These are Linux native benchmark timings, not iPhone event-to-screen latency or installed extension memory. Peak benchmark RSS includes loaded rows/index and must not be treated as extension RSS.
