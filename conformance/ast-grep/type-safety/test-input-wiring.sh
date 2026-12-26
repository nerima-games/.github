#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
action_root=$(cd -- "$root/.." && pwd -P)
fixture="$root/fixtures/new-finding"
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT
mkdir -p "$temporary/bin"
cat > "$temporary/bin/nix" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == develop && $2 == --command ]] || exit 2
shift 2
exec "$@"
EOF
chmod +x "$temporary/bin/nix"

binding=$(ruby -ryaml -e '
  action = YAML.safe_load_file(ARGV.fetch(0))
  print action.fetch("runs").fetch("steps").first.fetch("env", {}).fetch("TYPE_SAFETY_BASELINE", "")
' "$action_root/action.yml")
baseline=
if [[ $binding == '${{ inputs.type-safety-baseline }}' ]]; then
  baseline=baseline.json
fi

status=0
output=$(PATH="$temporary/bin:$PATH" GITHUB_ACTION_PATH="$action_root" GITHUB_WORKSPACE="$fixture" PUBLIC_API_BASELINE= TYPE_SAFETY_BASELINE="$baseline" bash "$action_root/run-consumer.sh" 2>&1) || status=$?
if [[ $status -ne 1 ]] || ! grep -Fq 'New type-safety occurrence' <<< "$output"; then
  printf 'Type-safety action input did not reject the new finding: status %s\n%s\n' "$status" "$output" >&2
  exit 1
fi
printf 'Passed type-safety action input wiring\n'
