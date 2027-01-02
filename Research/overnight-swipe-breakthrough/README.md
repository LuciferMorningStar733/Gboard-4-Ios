# Synapse Overnight Swipe Breakthrough — Reproducible Holdout Evidence

- **Engine Candidate Commit:** `fa35d1fc0292d72615eb38902bac956a8d4e4b43` (`research/overnight-swipe-breakthrough`)
- **Verified UI Base:** `91389a8a2857e0634844a107edc21c577cb30b32` (`mlai/synapse-heavy-qa`)
- **Historical B80 Reference:** `4bd22ee126df23e4552bd621090182dfb7828dce` (`origin/development/2.0-synapse`)

## Contents
- `bench/generate_holdout.py`: Deterministic generator (`seed=20270102`) for the sealed unseen holdout fixtures.
- `bench/holdout_manifest.json`: Exact counts and SHA-256 digests for all 4 holdout TSVs.
- `bench/holdout_swipe_500.tsv`: 500 unique unseen words (150 doubled-letter + 350 general).
- `bench/holdout_tap_1000.tsv`: 1,000 synthetic tap typos (`adj`, `omit`, `ins`, `trans`).
- `bench/holdout_prompts_100.tsv`: 100 multi-word free-running prompts (439 words total).
- `bench/holdout_protected_1000.tsv`: 1,000 protected literals, Hinglish/Dakhani, CLI, URLs, and numbers.
- `bench/holdout_bench.cpp`: Standalone C++17 A/B evaluator (6 speed/density conditions: `95ms`/`350ms`/`950ms` × `sparse`/`dense`).
- `results/baseline_holdout.{csv,log}` & `results/exp1_holdout.{csv,log}`: Full per-item CSVs and summary logs for `4bd22ee` vs `fa35d1f`.
- `Synapse-Overnight-Breakthrough-Report.md`: Full technical report and Phase A–E audit.

## Reproducibility (Linux / macOS)
Run from the repository root:

```bash
# 1. Run standard native test suite (builds engine.a and Shared/deletes.gbidx)
bash Tests/run.sh

# 2. Build engine.a and run holdout_bench on current HEAD (fa35d1f)
tmp=$(mktemp -d)
cxx=${CXX:-c++}
flags=(-IVendor/include -IVendor/lib -ICoreEngine -std=c++17 -O2 -pthread)
"$cxx" "${flags[@]}" -c CoreEngine/GlassBoardEngine.cpp -o "$tmp/engine.o"
for src in $(find Vendor/lib -name '*.cc'); do
  "$cxx" "${flags[@]}" -c "$src" -o "$tmp/$(basename "$src").o"
done
ar rcs "$tmp/engine.a" "$tmp"/*.o
"$cxx" "${flags[@]}" Research/overnight-swipe-breakthrough/bench/holdout_bench.cpp "$tmp/engine.a" -o "$tmp/holdout_bench"
"$tmp/holdout_bench" "EXP1_FA35D1F" "Research/overnight-swipe-breakthrough/bench" "$tmp/exp1_holdout.csv"
```
