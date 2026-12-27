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
run_case suppressed-all 1 'Type-safety suppression directive'
run_case suppressed-specific 1 'Type-safety suppression directive'
run_case suppressed-mts 1 'Type-safety suppression directive'
run_case suppressed-prefixed 1 'Type-safety suppression directive'
run_case suppressed-prefixed-specific 1 'Type-safety suppression directive'
run_case suppressed-block-prefixed 1 'Type-safety suppression directive'
run_case suppressed-trailing-text 1 'Type-safety suppression directive'
run_case suppressed-colon-after-text 1 'Type-safety suppression directive'
run_case suppressed-file 1 'Type-safety suppression directive'
run_case suppressed-tab 1 'Type-safety suppression directive'
run_case suppressed-ideographic-space 1 'Type-safety suppression directive'
run_case suppressed-file-unicode-space 1 'Type-safety suppression directive'
run_case definite-assignment 1 'New type-safety occurrence'
run_case unrelated-suppression 0 'Type-safety baseline matches'
run_case unrelated-suppression-with-finding 1 'New type-safety occurrence'

status=0
output=$(bash "$root/../run-in-consumer-devshell.sh" "$root/fixtures/new-finding" '' baseline.json 2>&1) || status=$?
if [[ $status -ne 1 ]] || ! grep -Fq 'New type-safety occurrence' <<< "$output"; then
  printf 'Type-safety input did not reject the new finding: status %s\n%s\n' "$status" "$output" >&2
  exit 1
fi
printf 'Passed action with type-safety input and a new finding\n'

output=$(bash "$scan" "$root/fixtures/new-finding" 2>&1)
if ! grep -Fq 'Conformance scan passed with no findings.' <<< "$output"; then
  printf 'The default scan changed: %s\n' "$output" >&2
  exit 1
fi
printf 'Passed default scan without type-safety input\n'

output=$(TYPE_SAFETY_SCAN=1 bash "$root/../run-in-consumer-devshell.sh" "$root/fixtures/new-finding" 2>&1)
if ! grep -Fq 'Conformance scan passed with no findings.' <<< "$output" || grep -Fq 'Type-safety baseline' <<< "$output"; then
  printf 'Inherited scan mode changed the action without its input: %s\n' "$output" >&2
  exit 1
fi
printf 'Passed action without type-safety input and with inherited scan mode\n'

status=0
output=$(TYPE_SAFETY_SCAN=1 bash "$root/../run-in-consumer-devshell.sh" "$root/../baseline-fixtures/new-finding/project" 2>&1) || status=$?
if [[ $status -ne 1 ]] || ! grep -Fq 'no-raw-exported-function-parameter' <<< "$output"; then
  printf 'Inherited scan mode changed a failing default scan: status %s\n%s\n' "$status" "$output" >&2
  exit 1
fi
printf 'Passed failing action without type-safety input and with inherited scan mode\n'

bash "$root/test-input-wiring.sh"
bash "$root/test-wiring-mutations.sh"

