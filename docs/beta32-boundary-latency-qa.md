# Beta 32: lower uncached word-boundary overhead

Version 2.0.31, build 32; parent Beta 31 (54bf325). This candidate does not change the canonical width-three automatic ranking or the manual suggestion strip. It bypasses manual-only fallback expansion and avoids copying unused strip items on the uncached word-boundary path. The cached result path is unchanged. When mutation is underway or the index is unavailable, correction still fails open to literal input.

## Measured native validation

- Compared the exact C API automatic decision, returned word and score for the old width-three path against the new boundary API on 13,228 corpus/synthetic inputs, repeated three times (39,684 pairs). Included jittered key touches, mechanical misspellings, protected literals, and unknown strings. 16,644 auto-positive observations; **zero differences**.
- Native host timing: canonical p50 99.918 us, p95 913.868 us, p99 2,603.51 us; boundary p50 67.507 us, p95 517.172 us, p99 2,114.38 us. Approximately 43% lower p95 in this microbenchmark; not an iPhone latency measurement. Alternated call order.
- Checks included correction disabled, explicit rejection, personal words, absent index, exact official command literals, non-ASCII/symbol literals.
- Eight native suites passed: benchmark_and_tests, check, blind, validation, glide, bursts, network, signature. Added durable C ABI equality and policy tests to Tests/check.cpp.
- Existing hosted BoundaryWidthTests exercise the actual Swift cached/uncached path. XCTest/IPA CI required before release.

No current matched comparison against calibrated Gboard exists. Results do not establish Gboard superiority or physical-device performance. Beta 30 failed one newly added off-centre thw expectation; Beta 31 corrects the fixture to reflect the existing protective policy.
