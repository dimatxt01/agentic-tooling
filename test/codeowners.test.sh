#!/usr/bin/env bash
# agentic init writes .github/CODEOWNERS from the template plus .claude/critical-paths, and never overwrites one.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
R="$(mktemp -d)"; trap 'rm -rf "$R"' EXIT
mkdir -p "$R/.claude"; printf '# money\nsrc/payments/*\n**/PayCard.tsx  # ui\n.claude/hooks/*\n' > "$R/.claude/critical-paths"
"$ROOT/bin/agentic" init "$R" >/dev/null || { echo "codeowners: init failed"; exit 1; }
C="$R/.github/CODEOWNERS"; pass=0; fail=0
want() { grep -qE "^$1 +@OWNER$" "$C" && pass=$((pass+1)) || { fail=$((fail+1)); echo "FAIL: no line for $1"; }; }
want '/\.claude/'; want '/\.github/'; want '/scripts/check\.sh'; want '/tests/acceptance/'
want '/src/payments/\*\*'; want '\*\*/PayCard\.tsx'
grep -q '^/\.claude/hooks' "$C" && { fail=$((fail+1)); echo "FAIL: .claude/ entry duplicated"; } || pass=$((pass+1))
echo "* @me" > "$C"; "$ROOT/bin/agentic" update "$R" >/dev/null
[ "$(cat "$C")" = "* @me" ] && pass=$((pass+1)) || { fail=$((fail+1)); echo "FAIL: update overwrote CODEOWNERS"; }
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
