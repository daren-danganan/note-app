#!/bin/zsh
set -euo pipefail
dir="$(dirname "$0")"
"$dir/test-all.sh" PerformanceTests
echo "▸ Launch budget"
"$dir/check-launch-budget.sh"
