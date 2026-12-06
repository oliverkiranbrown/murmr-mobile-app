#!/usr/bin/env bash
#
# Enforces the 400-line ceiling for hand-written Dart under lib/.
#
# Files listed in tool/file_length_allowlist.txt are pinned to a maximum line
# count (their length at the time the ceiling was introduced): they must never
# grow. Any other file under lib/ must be <= CEILING lines.
#
# Exits non-zero, with a clear message per offender, if the ceiling (or a pin)
# is breached. Deliberately dependency-free and POSIX-bash-3.2 friendly (macOS
# ships bash 3.2, which has no associative arrays) — a ~50-line script is easier
# to maintain than a metrics package, and this repo's DoD discourages new
# packages.
#
# INTERIM GATE: scheduled for replacement. Once the toolchain reaches Dart
# >= 3.12 (blocked by #82) this script, its self-test and the allowlist are
# deleted in favour of the `kx_lints` `file_length` rule (max_lines: 400)
# configured in analysis_options.yaml. Tracking issue: #89.
# Do not extend this script; fix the migration instead.
set -euo pipefail

CEILING=400
ALLOWLIST="tool/file_length_allowlist.txt"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Print the pinned maximum for $1, or nothing if it is not on the allowlist.
pin_for() {
  [ -f "$ALLOWLIST" ] || return 0
  awk -v f="$1" '
    { sub(/#.*/, "") }
    NF == 2 && $1 == f { print $2 }
  ' "$ALLOWLIST" | tail -n 1
}

failed=0

# --others includes a newly created but not-yet-added file, so the gate can't be
# dodged by leaving a big file untracked. List the whole `lib` tree (the
# `lib/**/*.dart` pathspec misses files directly under `lib/`) and filter to
# Dart files here.
while IFS= read -r file; do
  [ -f "$file" ] || continue
  case "$file" in
    *.dart) ;;
    *) continue ;;
  esac
  lines="$(wc -l < "$file" | tr -d '[:space:]')"
  pin="$(pin_for "$file")"
  if [ -n "$pin" ]; then
    if [ "$lines" -gt "$pin" ]; then
      echo "✗ $file grew to ${lines} lines (pinned at ${pin})."
      echo "  Split the file, or lower the pin — never raise it silently."
      failed=1
    fi
  elif [ "$lines" -gt "$CEILING" ]; then
    echo "✗ $file is ${lines} lines (ceiling ${CEILING})."
    echo "  Split it, or add a justified entry to ${ALLOWLIST}."
    failed=1
  fi
done < <(git ls-files --cached --others --exclude-standard -- lib)

if [ "$failed" -ne 0 ]; then
  exit 1
fi

echo "✓ every file under lib/ is within the ${CEILING}-line ceiling (or pinned in ${ALLOWLIST})."

