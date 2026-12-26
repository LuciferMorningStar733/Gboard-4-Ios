# Synapse Beta 24: genuine technical and informal literal protection

8,236 exact additional source-attested short and long words from Wiktionary
categories, explicitly attested Deccani transliteration, and LLVM standard
library/builtin and language keywords. Static bounded protection-only lookup;
no changes to ranking or generated corrections. Existing reviewed user fixes
retain precedence, pinned and rejected literals remain protected. The source
data, deterministic builder, distinct licences and attribution are retained.
No user conversations, network dependency, or generated Deccani spellings.

## Verification
- Exact frozen product `d34d9cc0f18336304c2c59a7715e62f3c753481e` (tree
  `7439f20fb06516444e2be7d457103734db79e6d9`), hosted iOS simulator/controller
  matrix vs released Beta23 `61cfbdc4538a6ae1b794a87e780a0c46a46e48e0`:
  https://github.com/LuciferMorningStar733/Gboard-4-Ios/actions/runs/51966858587.
  Both 10/10 XCTests, actual shipped index and independent corpus checksums.
- Actual contact #14: 188→191/209 exact, required173→176/189,
  protected125→128/129, clear48/60 unchanged, required wrong5→2.
  Stock Gboard's distinct actual Android normal-editor path:192/209,
  required173/189, protected126/129, clear47/60. Not equivalent physical
  typing tests; neither implies universal parity.
- Fresh #15:246→247/279 exact, required227→228/259, protected179→180/189,
  clear48/70 unchanged, required wrong10→9. No new false replacement.
  Cold/busy short literal protection1/6→6/6.
- Actual hosted callback-paced #14 and #15:1,602 chars total, 4/4 literal
  passages exact, plain ~90 WPM, mixed 76–86 WPM including mode overhead,
  four correction passages not wholly exact, zero hitbox misses or
  lost/reordered selected characters. 58 explicit reversed-lift replay pairs
  across364 chars at ~91 WPM, exact literal passage; two correction passages
  have remaining withheld typos. 28 rapid swipe→tap cases:22/28 decoded
  exactly, all28 suffixes preserved, zero geometry misses, unchanged.
  Optional emoji picker-paced rows unavailable to the harness; all six
  distinct requested catalogue entries present, not a claim of UI selection.
- Boundary callback p95 varied from1.24→1.31ms (#14) and1.22→3.14ms
  (#15), with correction-on mixed pace unchanged. This is hosted timing,
  not physical iPhone touch/haptic/screen-render latency.
- Source-covered8,236 forms:7,639→8,236 preserved,597 avoided rewrites;
  not independent accuracy. Matched native prior #11 +1, #14 +3, fresh
  #15 +2. Broad22,978 synthetic English clean/mutation exact unchanged,
  wrong215→214;18,572 other independent negative rows unchanged across
  synthetic unknown, newer WordNet, geographic names and real Roman Hindi.
- All eight standard native tests, new permanent source-derived protection
  regressions, and original user override/undo behaviour retained.
- Physical iPhone feedback and unresolved mixed-language/rare spelling
  correction cases remain necessary. No claim of 100% correction accuracy.
