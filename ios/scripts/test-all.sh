#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/../Packages"
failed=0
for package in */Package.swift; do
  dir="${package:h}"
  echo "▸ $dir"
  swift test --package-path "$dir" || failed=1
done
exit $failed
