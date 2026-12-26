#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 1 && $# -le 3 ]] || {
  printf 'Usage: run-in-consumer-devshell.sh <consumer-root> [public-api-baseline] [type-safety-baseline]\n' >&2
  exit 2
}

action_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
consumer_root=$1
baseline=${2:-}
type_safety_baseline=${3:-}

cd -- "$consumer_root"
ast-grep test --config "$action_root/sgconfig.yml"
TYPE_SAFETY_SCAN=0 bash "$action_root/scan.sh" "$consumer_root" "$baseline"
if [[ -n $type_safety_baseline ]]; then
  ast-grep test --config "$action_root/type-safety/sgconfig.yml"
  TYPE_SAFETY_SCAN=1 bash "$action_root/scan.sh" "$consumer_root" "$type_safety_baseline"
fi
