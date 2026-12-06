#!/usr/bin/env bash
#
# Proves tool/check_file_length.sh behaves correctly:
#   1. it passes on the current (clean) tree, and
#   2. it fails on an oversized, un-allowlisted file.
#
# Run locally, or from CI, to guard the gate itself against regressions.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "→ the gate should pass on the current tree"
./tool/check_file_length.sh

oversized="lib/zzz_file_length_gate_test.dart"
cleanup() { rm -f "$oversized"; }
trap cleanup EXIT

# 450 comment lines => 450 > the 200-line ceiling, and the file is not on the
# allowlist, so the gate must reject it.
seq 1 450 | sed 's/^/\/\/ oversized test line /' > "$oversized"

echo "→ the gate should fail on an oversized, un-allowlisted file"
if ./tool/check_file_length.sh; then
  echo "✗ the gate passed on an oversized file — it should have failed."
  exit 1
else
  echo "✓ the gate failed on an oversized file, as required."
fi
