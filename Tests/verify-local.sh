#!/bin/bash
set -euo pipefail
for command in 'bash Tests/run.sh' 'node Tests/relay.mjs' 'python3 Tests/static.py' 'python3 Tests/geometry.py'; do
 echo "$ $command"
 $command
done
