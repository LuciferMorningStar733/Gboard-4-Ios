# QA 33–35: exact mechanical swap manual suggestion

Base Beta28 candidate 0ac28993d3be9c9bad4145e211c30ab9f7527b40; Beta27 4138189b4c5db454dcdadfdb472d232959db5d2b. Native host mapped 88,468-word index. Source tokens drawn from existing licensed ranked/protection tables, seeded independent sampling of ranked swaps, omissions, neighbour substitutions, protected ranked/attested literals and unranked exact attested swaps. Excluded prior QA token strings from fetched existing QA branches. Fresh fixtures (1,160 each) are synthetic diagnostics, not representative natural error rates, physical touch or actual Gboard scores. No new vocabulary, no heldout spelling mappings. All fresh candidate data excluded dev and sealed #33; #35 also excludes #34. SHA256:
- dev33 6e288dc6e53a3dbc6c9797f7b716a58d1a680b203278a794136fc5385e638215
- sealed33 a0a403ea4d8871547cd0c21d2370d79ef68f42ecb6eb8e7904a4251a28c626fb
- fresh34 899595d09a7db5695de00577792ec6fa5323acdaf00f7db9ff9bcdd50891cdc4
- fresh35 00f25c19cf59609807382f496142548737489b2194e92f08cfa7d4b7974c7afc

Beta27 vs Beta28 sealed33: all 1,160 committed outputs identical; rare attested swaps top3 from 0/180 to 131/180; 400/400 known literals preserved both. Beta28 actual native max_out=1 vs max_out=3 boundary results identical across 1,160 dev33 and 1,160 sealed33 rows.

New candidate: when a spare native result exists and no automatic suggestion, test unique exact interior adjacent swaps in existing full lexical universe. Keep attested-only unknown raw guard, learned and rejected protection. No automatic edits; preserve primary and all existing native candidates. Swift inserts a raw literal at index one and displays three buttons, so place mechanical choice second in native list rather than third; otherwise it may be hidden. UI projection ignores independent optional contextual joins/learning/place adjustments; real hosted test added and required.

Fresh34 n=1,160: attested-swap top3 130→171/180; all native commits unchanged, no previously returned native option lost, all other categories unchanged. Three-button projection also 130→171/180. Fresh35 n=1,160: attested-swap top3/visible projection 127→175/180; all native commits unchanged, no previously returned native option lost; all other categories unchanged. Existing inherited auto false replacements remain; no claim of automatic Gboard superiority. Native regression test with exact manual target, no auto, boundary, rejection, pin passes; dedicated hosted Swift test tests actual strip and selection.

Source files include fixed inputs and replay programs with controlled synthetic off-centre contacts. Timings are native host only, not iPhone latency. The production candidate must pass standard device package and simulator gate before being installable.

All eight native release suites passed with the final second-position candidate, against the same mapped index. Final engine SHA256 bffbdc07f26c0fdb19189d01aab8f3811804e0d4a044255500dea9578fbb91ca (comment-only final source hash).
