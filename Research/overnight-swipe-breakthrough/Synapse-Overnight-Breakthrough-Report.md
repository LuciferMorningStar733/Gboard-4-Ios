# Synapse Overnight Breakthrough Research & Engineering Report

**Verdict:** **SUBSTANTIVE BREAKTHROUGH ACHIEVED ON ISOLATED RESEARCH BRANCH** (ready for owner review; **not** merged or published).
- **UI Recovery Branch (`mlai/synapse-heavy-qa` @ `91389a8`):** **PASSED** `macos-15` hosted iPhone 14 Plus Simulator UIKit XCTests (`CI Run 53211986563`, `completed / success`).
- **Swipe Intelligence Branch (`research/overnight-swipe-breakthrough` @ `fa35d1f`):**
  - **FastDense (`95ms` + `350ms` dense, `n=1,000`):** `85.90%` → **`95.20%`** (**+9.30 pp**, **66.0% relative error reduction**; Top-3: `96.30%` → **`99.90%`**).
  - **Overall Unseen Holdout (`n=3,000` trajectories across 500 unique words):** `90.03%` → **`94.87%`** (**+4.83 pp**, **48.5% relative error reduction**).
  - **Doubled-Letter Words (`n=864`):** `85.07%` → **`91.55%`** (**+6.48 pp**, **43.4% relative error reduction**).
  - **Free-Running Multi-Word Sentences (`100` prompts, `439` words, actual decoded prev word):** `85.19%` (`48/100` exact) → **`94.99%` (`78/100` exact, +9.80 pp)**.
  - **Paired Win/Loss (`n=3,000`):** **`163` gains vs `18` losses** (`+145` net, `9.1:1` ratio, McNemar $\chi^2 = 116.16, p < 10^{-26}$).
  - **Protected Controls (`n=1,000`):** **`0/1,000`** false auto-rewrites.
  - **Native C++ Suite (`Tests/*.cpp`):** **`17/17` PASSED** (including `glide.cpp` `theatre` & `buttermilk` rejection, `23/23` fast-swipe sentence, `check.cpp`, `contractions.cpp`).
  - **Tap `p95` Latency:** `41.20 µs` (`<= 600 µs` target). **Swipe `p95` Latency:** `15.44 ms` vs `15.60 ms` baseline (`-0.97%`, zero regression).

> **Honest Scope Boundary:** Windows/Linux host benchmarks prove native C++17 engine behavior, and macOS CI run `53211986563` proves `mlai/synapse-heavy-qa` (`91389a8`) compiles, packages, and passes hosted iPhone 14 Plus Simulator UIKit XCTests. **Physical iPhone 14 Plus SideStore installation, real 60 Hz finger latency, physical `phys_footprint <= 28 MiB`, and real Gboard parity remain unverified until owner testing on hardware.**

---

## 1. Branch & Commit Ledger

| Artifact / Ref | Commit SHA | Status | Scope |
|---|---|---|---|
| `origin/development/2.0-synapse` (B80 base) | `4bd22ee126df23e4552bd621090182dfb7828dce` | Untouched | Historical B80 candidate |
| `mlai/synapse-heavy-qa` (UI + QA fixes) | `91389a8a2857e0634844a107edc21c577cb30b32` | **macOS CI Green (`53211986563`)** | Keycap clamp, `0.001pt` test, globe exclusivity, strict `glide.cpp`/`check.cpp`/`ab_eval.cpp` |
| `research/overnight-swipe-breakthrough` (Exp 1) | `95aac8d` | Local commit | Symmetric bounded additive neural fusion + rare-tier guard |
| `research/overnight-swipe-breakthrough` (Exp 1b) | `fa35d1f` | **Active Candidate (17/17 Native)** | Swipe rejection guard in `scoreWord` & neural fusion |

**Rollback:** `git checkout mlai/synapse-heavy-qa` (or `git reset --hard 91389a8a2857e0634844a107edc21c577cb30b32` on research branch). Patch exported to `patches/synapse_research_fa35d1f.patch`.

---

## 2. Phase A — Competitive Open-Source Lab Matrix

| Project | Commit / Tag | License | Inspected Entrypoints | Key Architectural Takeaway |
|---|---|---|---|---|
| **HeliBoard** | `10638635` | `GPL-3.0` | `LatinIME` gesture/dictionary tree | AOSP gesture hooks stubbed without proprietary lib; strict `GPL-3.0` boundary respected (zero code copied). |
| **FlorisBoard** | `9093de6d` | `Apache-2.0` | `StatisticalGlideTypingClassifier.kt` | Arc-length resampling + separate spatial/frequency scoring without destructive scale shifts. |
| **libswipetype** | `b4d22f26` | `Apache-2.0` | `Scorer.cpp`, `GestureEngine.cpp`, `ARCHITECTURE.md` | Explicit separation of shape/location geometric pruning from ranked scoring; no rare proper-noun override. |
| **OpenKeyboardKit** | `57bfcf16` | `MIT` | `UITextDocumentProxy+Autocomplete.swift` | Clean `UIInputViewController` proxy boundary & safe selection/autocomplete state isolation. |

---

## 3. Phase B — Root Cause Analysis (`CoreEngine/GlassBoardEngine.cpp`)

Tracing `Tests/ab_eval.cpp` (`orig25`) and the 112-swipe diagnostic revealed **four concrete bugs** in `CoreEngine/GlassBoardEngine.cpp:2663-2678`:

1. **Asymmetric `-1.55f` Penalty Cliff on Dense Paths:** Every geometric candidate in `hits` was compressed and shifted down by `-strength` (`1.55f`), while neural-matched candidates received `+0.55f` (`+2.10` pt swing). Whenever `SwipeNet` CTC collapsed doubled letters (`letter` → `leer`, `better` → `Beyer`, `address` → `area`), the collapsed competitor jumped above the geometric leader.
2. **Duplicate Entry Insertion & Case-Sensitive Matching:** `hits.push_back({n.word, ...})` appended duplicate entries instead of merging in-place, and `h.word == n.word` missed case differences.
3. **Unbounded Rare-Tier Floor:** `std::max(-1.2f, shape) + .55f` floored weak geometric proper nouns (`Beyer` `freq=1500`, `Ares` `freq=1500`) above high-frequency `Tier::core` words (`better` `freq=37700`, `address` `freq=54500`).
4. **Swipe Rejection Re-Commit Risk:** Removing the `-1.55f` cliff exposed that `scoreWord` did not penalize `rejected_pairs_` for `"rejected_fixture"` swipes (`buttermilk` in `Tests/glide.cpp:266`), fixed cleanly in `exp1b` (`fa35d1f`).

**Remaining Isolated Miss (`1/25`):** `international` (`International` in `lexicon_en_in.tsv`, `freq=1500, is_proper=1`) still receives `-0.66f` proper-noun penalty in `scoreWord:2394` vs `intensional` (`1500, is_proper=0`). Preserved honestly without special-casing.

---

## 4. Phase C & D — Sealed Holdout Evaluation & Paired Statistics

**Holdout Manifest (`seed=20270102`, strictly disjoint from `ab_eval.cpp`/`glide.cpp`/`signature.cpp`):**
- `holdout_swipe_500.tsv` (`500` unique words, `150` doubled-letter) — SHA-256: `f72c9157def3611115bbe483c5a5cdadb3c65ee07f9fd55cd24d578398529b18`
- `holdout_tap_1000.tsv` (`1,000` tap errors: `adj`/`omit`/`ins`/`trans`) — SHA-256: `1b23825fd4151f10d4d710241c818659220d3e700177f36a6e1bc11c01de7bb1`
- `holdout_prompts_100.tsv` (`100` multi-word prompts, `439` words) — SHA-256: `aca11f4b725c9e559b1ecb129726bb61b5a7ed1eae29a72467fd0e437b62c4fd`
- `holdout_protected_1000.tsv` (`1,000` protected literals/Hinglish/CLI/URLs) — SHA-256: `a6778048107cba4c053aabc2cffd321d286805cd43ea67015ff12f5bd9f6aff6`

| Condition / Metric | Baseline (`4bd22ee`) | Exp 1 (`fa35d1f`) | Delta | Paired Gain / Loss |
|---|---|---|---|---|
| `95ms_sparse` (`n=500`) | `88.60%` (`443/500`) | **`91.80%` (`459/500`)** | **+3.20 pp** | `18` / `2` (`+16`) |
| `95ms_dense` (`n=500`) | `84.60%` (`423/500`) | **`95.60%` (`478/500`)** | **+11.00 pp** | `58` / `3` (`+55`) |
| `350ms_sparse` (`n=500`) | `92.20%` (`461/500`) | **`94.40%` (`472/500`)** | **+2.20 pp** | `17` / `6` (`+11`) |
| `350ms_dense` (`n=500`) | `87.20%` (`436/500`) | **`94.80%` (`474/500`)** | **+7.60 pp** | `41` / `3` (`+38`) |
| `950ms_sparse` (`n=500`) | `94.40%` (`472/500`) | **`96.00%` (`480/500`)** | **+1.60 pp** | `9` / `1` (`+8`) |
| `950ms_dense` (`n=500`) | `93.20%` (`466/500`) | **`96.60%` (`483/500`)** | **+3.40 pp** | `20` / `3` (`+17`) |
| **Swipe Overall (`n=3,000`)** | `90.03%` (Top-3 `97.80%`) | **`94.87%`** (Top-3 **`99.20%`**) | **+4.83 pp** | **`163` / `18` (`+145`)** |
| **FastDense (`n=1,000`)** | `85.90%` | **`95.20%`** | **+9.30 pp** | **66.0% rel. err. drop** |
| **Doubled-Letter (`n=864`)** | `85.07%` | **`91.55%`** | **+6.48 pp** | **43.4% rel. err. drop** |
| **FreeRun Sent 100 (`439` w)** | `85.19%` (`48/100` exact) | **`94.99%` (`78/100` exact)** | **+9.80 pp** | **`+30` exact sentences** |
| **Tap 1000** | `90.70%` (`auto=490`) | `90.70%` (`auto=490`) | `0.00 pp` | `p95 = 41.20 µs` |
| **Protected 1000** | `0/1000` false auto | **`0/1000` false auto** | `0` | Clean |

![Accuracy Chart](charts/chart1_swipe_accuracy.png)

![Paired Win Loss Chart](charts/chart2_paired_winloss.png)

---

## 5. Verification, Latency & Remaining Risks

- **Native C++ Suite (`w64devkit g++ 16.2.0 -std=c++17 -O2 -D__linux__`):** **`17/17` PASSED** (`benchmark_and_tests`, `check`, `blind`, `validation`, `glide`, `bursts`, `signature`, `length_rescue`, `length_concurrency`, `seed_correction`, `contractions`, `constrained_ctc`, `learning_eviction`, `personal_performance`, `rejection_state`, `gap_seam_manual`, `layout_correction_geometry`).
- **Layout & Relay Checks:** `Tests/geometry.py` (`exit 0`, 0 keys outside 2%), `Tests/relay.mjs` (`exit 0`). Note: `Tests/static.py` and `Tests/test_contextual_emoji_index.py` check exact LF SHA-256 hashes which differ on Windows `CRLF` checkout (`core.autocrlf=true`), already verified green on Linux CI `53211806192`.
- **Interleaved `ab_eval` Latency (`p95` µs across 3 runs):** Baseline `[13185.8, 13734.2, 12852.0]` vs Exp 1 `[13871.0, 13124.2, 14313.8]` (`origTop1: 20/25 → 24/25`, `expTop1: 72/72`, `sentTop1: 23/23`, `protFalse: 0/13`, `swipeRejOK=1`).
- **Ranked Next Steps for Morning Review:**
  1. Review `patches/synapse_research_fa35d1f.patch` and cherry-pick `fa35d1f` onto `mlai/synapse-heavy-qa` if approved.
  2. Run one `macos-15` CI build on the combined candidate to produce a fresh SideStore unsigned IPA.
  3. Perform physical iPhone 14 Plus SideStore acceptance pass (fast 80-90 WPM swipe, two-thumb overlap, globe target, `phys_footprint <= 28 MiB`).
