#!/usr/bin/env bash
# The checks a change must pass before a PR: typecheck, lint, unit tests. The Stop hook runs this at the end
# of every agent turn and CI runs it on every PR, so keep it under about two minutes. Slow checks (e2e, UI
# screenshots, simulators, emulators) belong in CI only.
# Written by agentic init from the detected stack. This file is yours: edit the commands to fit the repo.
set -uo pipefail
cd "$(dirname "$0")/.."
export CI=true
failed=(); todos=(); ran=0
run()  { local name="$1"; shift; ran=$((ran+1)); echo "▶ $name: $*"; if "$@"; then echo "✓ $name"; else echo "✗ $name"; failed+=("$name"); fi; }
todo() { echo "TODO: $*"; todos+=("$*"); }

# @STACK@

echo
for t in ${todos[@]+"${todos[@]}"}; do echo "TODO (fill in scripts/check.sh): $t"; done
if [ ${#failed[@]} -gt 0 ]; then echo "Failed: ${failed[*]}"; exit 1; fi
# locally an empty check only warns; in CI it fails, so a repo can't pass on no checks at all
if [ "$ran" = 0 ] && [ "${GITHUB_ACTIONS:-}" = true ]; then echo "No checks ran: fill in scripts/check.sh"; exit 1; fi
echo "All checks passed"
