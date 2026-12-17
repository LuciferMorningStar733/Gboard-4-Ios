#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for src in CoreEngine/benchmark_and_tests.cpp Tests/check.cpp Tests/blind.cpp Tests/validation.cpp Tests/glide.cpp Tests/bursts.cpp; do
  ${CXX:-c++} -ICoreEngine -Wall -Wextra -std=c++17 -O2 CoreEngine/GlassBoardEngine.cpp "$src" -o "$tmp/test"
  python3 - "$tmp/test" <<'PY'
import sys,resource,subprocess
subprocess.run([sys.argv[1]],check=True)
print('Peak RSS MiB',round(resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss/(1048576 if sys.platform=="darwin" else 1024),2))
PY
done
