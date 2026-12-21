#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cxx=${CXX:-c++}
flags=(-ICoreEngine -Wall -Wextra -std=c++17 -O2)
"$cxx" "${flags[@]}" -c CoreEngine/GlassBoardEngine.cpp -o "$tmp/engine.o"
if [[ "$(uname -s)" == Darwin ]]; then flags+=(-framework Accelerate); fi
# Never regenerate from a previously mapped index.
printf 'Synapse index placeholder\n' > Shared/deletes.gbidx
"$cxx" "${flags[@]}" "$tmp/engine.o" Tests/build_index.cpp -o "$tmp/index"
"$tmp/index"
for src in CoreEngine/benchmark_and_tests.cpp Tests/check.cpp Tests/blind.cpp Tests/validation.cpp Tests/glide.cpp Tests/bursts.cpp; do
  "$cxx" "${flags[@]}" "$tmp/engine.o" "$src" -o "$tmp/test"
  python3 - "$tmp/test" <<'PY'
import sys,resource,subprocess
subprocess.run([sys.argv[1]],check=True)
print('Peak RSS MiB',round(resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss/(1048576 if sys.platform=="darwin" else 1024),2))
PY
done
