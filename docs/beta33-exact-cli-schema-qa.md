# Beta 33: exact CLI/API identifier preservation

Version 2.0.32 build 33, intended parent Beta 32 (239c4101). Three discrete factual identifier spellings verified using the official Bun CLI documentation, DKMS project README and OpenAPI 3.1.0 specification. Keep exact `bunx`, `dkms` and `openapi` literals instead of auto replacing them with `bun`, `dms` and `openai`; no ranking words, weights, code or bulk data imported. Existing broad regional protection proposals remain withheld pending safe evidence.

Fresh mixed 406-row test frozen before evaluation (SHA-256 `115ab48f33502fa0d897dc1629881149827975762ecbd167b5656ad42436dfb0`): Beta27 387 exact, Beta32 387 exact, candidate 390 exact; 3 changed correct literals and no unrelated automatic differences. Categories include ordinary omissions/swaps/repeats, technical literals, roman-Hindi, informal slang, mixed cases/symbols/emojis. 41/41 mixed symbol/case literals unchanged. This is native C++ synthetic data, not hosted typing speed or matched Gboard. The three protected tokens were selected following the test, so the result is development evidence, not an independent holdout.

Combined 12,722 rows frozen SHA-256 `5d21ec1cecfdd34eaae1826a7350e0251ed1930e74b4d8cf5c4a04994f8f2d25`: varied context, jittered contacts, existing regional and structural holdouts and explicit neighbouring literal/typo controls. 27 automatic decisions changed, all exact three identifiers now retained; zero observed automatic losses, no other manual suggestion sequence changed. Intentionally typing an exact identifier that is also an accidental typo for another term may still need manual correction; don't claim universal accuracy.

Native width1/3 regressions, exact source attestation, and actual Swift cold/warm controller test rows added. Hosted iOS gate and release verification required. No fresh valid matched Gboard score.

All eight native release suites passed: benchmark_and_tests, check, blind, validation, glide, bursts, network, signature. Beta32 parent passed 113/113 hosted tests and its public IPA was independently verified.
