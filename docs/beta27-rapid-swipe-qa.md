# Synapse Beta 27: conservative precise swipe recovery

Independently tested 63-line offline decoder change adds a source-attested
unranked literal only on a tightly bounded timed trajectory with a unique
geometric candidate. No frequency ranking additions, learned/profile writes,
ambiguous repeated/collinear spellings, or overridden rejection. Beta26
technical tap recovery is unchanged.

Exact independent candidate 6d24692cd5a87b07deba337e00787bb082505e5c,
tree 8b6cfdc6965a70965536cce41ec2c217b1af5a07, #18 corpus frozen after
candidate (51fe2725322ef3384a3c52fce79846cc9f4c0979).

- Matched native #16 required swipe paths 8/16 to 12/16; #18 independent
  18/30 to 20/30. All other #18 paths unchanged including paired ambiguous
  traces and fictional unknowns, 800 seeded known/noisy/unknown negatives
  unchanged. Fixed #11/#14 unchanged, #17 exploratory +1.
- Actual hosted candidate #18: 20/30 required swipe paths; all four required
  rapid tap-to-swipe-to-tap transitions exact, two exploratory multilingual
  transitions wrong (both surrounding words retained). 66/66 prefixes and
  suffixes retained. 29/66 exact, 33/66 accepted including alternate
  physically ambiguous paths. Three rollover sequences, 335 characters,
  about 91 WPM, 47 reversed lifts and guarded movements, zero accidental
  glides, selected keys and output exact.
- Candidate host test 2/2 green (real controller and existing classifier
  callbacks; not actual two-thumb hardware input):
  https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51973597789
  Paired hosted baseline cancelled before execution; matched baseline is
  native, not hosted. Eight existing native suites passed on isolated
  candidate. Standard combined release suite must also pass.
- Native swipe completion p95 35.90 to 42.32ms on 334 mixed paths. This is
  roughly +6.4ms at completion, not measured physical iPhone latency.
  No claim of perfect recognition or parity: physically indistinguishable
  paths remain ambiguous; unfamiliar multilingual swipes remain challenging.
