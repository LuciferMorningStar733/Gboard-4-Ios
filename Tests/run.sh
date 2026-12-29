#!/bin/bash
set -euo pipefail
python3 Tests/build_cold_ranked.py --check
python3 Tests/test_cold_lookup.py
python3 Tests/test_emoji_catalog.py
python3 Tests/test_emoji_hinglish.py
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cxx=${CXX:-c++}
flags=(-IVendor/include -IVendor/lib -ICoreEngine -Wall -Wextra -std=c++17 -O2 -pthread)
"$cxx" "${flags[@]}" -c CoreEngine/GlassBoardEngine.cpp -o "$tmp/engine.o"
for src in $(find Vendor/lib -name '*.cc'); do
  "$cxx" "${flags[@]}" -c "$src" -o "$tmp/$(basename "$src").o"
done
ar rcs "$tmp/engine.a" "$tmp"/*.o
if [[ "$(uname -s)" == Darwin ]]; then flags+=(-framework Accelerate); fi
# Never regenerate from a previously mapped index.
printf 'Synapse index placeholder\n' > Shared/deletes.gbidx
"$cxx" "${flags[@]}" Tests/build_index.cpp "$tmp/engine.a" -o "$tmp/index"
"$tmp/index"
# Full RGI and mixed Unicode ABI controls are generated from the pinned
# product catalogue. No external corpus or generated fixture is checked in.
python3 Tests/unicode_boundary.py "$tmp/unicode.tsv"
for source in Tests/unicode_boundary.cpp Tests/unicode_interleave.cpp; do
  "$cxx" "${flags[@]}" "$source" "$tmp/engine.a" -o "$tmp/unicode-test"
  "$tmp/unicode-test" "$tmp/unicode.tsv"
done
for src in CoreEngine/benchmark_and_tests.cpp Tests/check.cpp Tests/blind.cpp Tests/validation.cpp Tests/glide.cpp Tests/bursts.cpp Tests/network.cpp Tests/signature.cpp Tests/length_rescue.cpp Tests/length_concurrency.cpp Tests/seed_correction.cpp Tests/gif_media_safety.cpp Tests/gif_media_budget.cpp Tests/bridge_safety.cpp Tests/contractions.cpp Tests/constrained_ctc.cpp Tests/learning_eviction.cpp Tests/personal_performance.cpp Tests/rejection_state.cpp Tests/gap_seam_manual.cpp Tests/layout_correction_geometry.cpp; do
  "$cxx" "${flags[@]}" "$src" "$tmp/engine.a" -o "$tmp/test"
  python3 - "$tmp/test" <<'PY'
import sys,resource,subprocess
subprocess.run([sys.argv[1]],check=True)
print('Peak RSS MiB',round(resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss/(1048576 if sys.platform=="darwin" else 1024),2))
PY
done
