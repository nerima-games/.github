#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
scan="$root/../scan.sh"

run_case() {
  local name=$1 expected=$2 marker=$3 status=0 output
  output=$(TYPE_SAFETY_SCAN=1 bash "$scan" "$root/fixtures/$name" baseline.json 2>&1) || status=$?
  if [[ $status -ne $expected ]] || ! grep -Fq "$marker" <<< "$output"; then
    printf 'Case %s: expected status %s and %s, got %s:\n%s\n' "$name" "$expected" "$marker" "$status" "$output" >&2
    exit 1
  fi
  printf 'Passed %s\n' "$name"
}

run_case new-finding 1 'New type-safety occurrence'
run_case exact-match 0 'Type-safety baseline matches'
run_case stale-baseline 1 'Stale type-safety baseline occurrence'
run_case no-findings 0 'Type-safety baseline matches'

output=$(bash "$scan" "$root/fixtures/new-finding" 2>&1)
if ! grep -Fq 'Conformance scan passed with no findings.' <<< "$output"; then
  printf 'The default scan changed: %s\n' "$output" >&2
  exit 1
fi
printf 'Passed default scan without type-safety input\n'

