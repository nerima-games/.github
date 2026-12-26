#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT

for mutation in devshell wrapper action; do
  cp -R "$root/.." "$temporary/$mutation"
  python3 - "$temporary/$mutation" "$mutation" <<'PY'
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
mutation = sys.argv[2]
if mutation == "devshell":
    path = root / "run-in-consumer-devshell.sh"
    old = """if [[ -n $type_safety_baseline ]]; then
  ast-grep test --config "$action_root/type-safety/sgconfig.yml"
  TYPE_SAFETY_SCAN=1 bash "$action_root/scan.sh" "$consumer_root" "$type_safety_baseline"
fi
"""
    new = ""
elif mutation == "wrapper":
    path = root / "run-consumer.sh"
    old = ' "$baseline" "$type_safety_baseline"'
    new = ' "$baseline"'
else:
    path = root / "action.yml"
    old = "        TYPE_SAFETY_BASELINE: ${{ inputs.type-safety-baseline }}\n"
    new = ""
text = path.read_text()
if text.count(old) != 1:
    raise SystemExit(f"Mutation {mutation} did not match exactly once")
path.write_text(text.replace(old, new))
PY
  status=0
  output=$(bash "$temporary/$mutation/type-safety/test-input-wiring.sh" 2>&1) || status=$?
  if [[ $status -ne 1 ]] || ! grep -Fq 'Type-safety action input did not reject the new finding' <<< "$output"; then
    printf 'Mutation %s was not detected: status %s\n%s\n' "$mutation" "$status" "$output" >&2
    exit 1
  fi
  printf 'Detected wiring mutation: %s\n' "$mutation"
done
