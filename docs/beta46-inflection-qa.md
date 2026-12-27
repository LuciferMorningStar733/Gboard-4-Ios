# B46 candidate — productive inflection literal safety

The compact ranked dictionary contains many ordinary base stems but cannot contain every lawful plural and verb inflection. Previously it frequently treated valid unranked lowercase forms as an insertion typo and replaced them with the base stem. B46 does not add any ranked word or exception table. It withholds the automatic stem rewrite if the unknown raw input is a standard productive inflection (regular s/es/ies, ed/ied, ing and consonant doubling) of the actual already-proposed ordinary non-proper stem. The stem remains an explicit manual suggestion; no user learning or profile change is done by the guard itself. Known/attested/learned/pinned/rejected, non-ASCII and capitalised tokens retain existing guard behavior. Normal typed context and exact boundary policies agree.

Development validation (1,000 valid out-of-vocabulary lowercase dictionary spellings absent from the ranking/attested tables): B45 782→942 preserved, +160, 0 clear-typo losses. The previous independently frozen B45 regression set had 1,500 valid OOV controls: 1,171→1,425, +254; all 15,977 independent motor typo decisions unchanged. This is an algorithmic literal-safety improvement, not a new clear-typo repair count.

## New frozen independent test

Source `QA/InflectionSafety/generate.py`, reusing the prior published mechanical generator definitions and same pinned licensed SCOWL dictionary source solely as negative valid OOV controls. All new raw inputs disjoint from earlier motor/TSI corpora. New sealed file SHA256 `53eda3b203d54ecbfaeb61081e4ee9dc6794941139e584dccf18ff7ee3106c9c`, 14,648 rows. The actual model source was frozen before evaluation; no target spellings added or special cased.

| Lane | B45 | B46 candidate | Change |
|---|---:|---:|---:|
| 3,000 genuine unranked lowercase dictionary spellings | 2,364 preserved | 2,866 preserved | +502 |
| 6,003 novel raw motor errors on familiar targets | 3,447 correct | 3,447 | 0 |
| 5,645 motor errors on previously unseen targets | 3,710 correct | 3,710 | 0 |
| 5,098 fixed clean/CLI/slang controls | 5,098 preserved | 5,098 | 0 |

0 prior correct losses, 0 new wrong edits, 0 full-width versus boundary mismatches on the new corpus. Existing real-aligned TSI regression unchanged (dev 466/588 independent motor corrections, held 72/86, all clean and valid collisions preserved). The valid OOV stress accuracy improved 78.80%→95.53%, still below the >=99% broad literal target; 134 deliberate OOV cases remain wrongly edited. The actual iPhone extension memory/latency and stock Android Gboard matched gates remain unverified. User should not equate these synthetic/authorised public-source benchmarks with live phone parity.

## Final implementation and native verification

The length-first, allocation-free suffix test matched the frozen original morphology candidate on all 14,648 independent rows and all 5,098 clean decision records. The final native `Tests/run.sh` exited successfully (all eight suites, including the new productive-inflection regression test, canonical width-three boundary equivalence and existing swipe tests).

Controlled Linux host CPU timing: both engines rebuilt with identical `-O2` flags and vendor objects; same pinned core, shared mapped index, sequential ABBA/ABBA order, four separate runs per engine. On the 2,185-row hard mixed sample, B45 CPU p95 628–1,161 μs (median 798), B46 385–1,065 μs (median 594). On 5,098 clean controls B45 113–176 μs (median 153), B46 90–150 μs (median 138); maximum process peak RSS on hard sample 13,972/13,912 KiB respectively. Virtual host variation remains large; this shows no apparent timing regression, not a reliable universal <=600 μs claim, and is not iOS extension RSS.
