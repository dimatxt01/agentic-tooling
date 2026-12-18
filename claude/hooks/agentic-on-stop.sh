#!/usr/bin/env bash
# Claude Code Stop hook: the agent can't finish while scripts/check.sh fails.
# Exit 2 sends it back with the last 80 lines of output on stderr. After three failures in a row it lets
# the agent stop (exit 0) with a systemMessage, so a check it can't pass doesn't loop forever.
# Skips when scripts/check.sh is missing, when nothing changed since the last pass, and when nothing changed
# since it last gave up on a failing tree. AGENTIC_STOP_CHECKS=0 turns it off.
[ "${AGENTIC_STOP_CHECKS:-1}" = 0 ] && exit 0
cd "${CLAUDE_PROJECT_DIR:-$PWD}" || exit 0
[ -f scripts/check.sh ] || { echo "no scripts/check.sh: skipped"; exit 0; }

state="${TMPDIR:-/tmp}/agentic-check-$(printf '%s' "$PWD" | cksum | cut -d' ' -f1)"
# fingerprint of the work tree: HEAD, tracked changes and untracked file contents (empty outside git: never skip)
tree=""
if git rev-parse --git-dir >/dev/null 2>&1; then
  tree="$(git rev-parse HEAD 2>/dev/null; git status --porcelain; git diff HEAD 2>/dev/null | cksum
    git ls-files --others --exclude-standard -z | xargs -0 cat 2>/dev/null | cksum)"
fi
same() { [ -n "$tree" ] && [ -f "$1" ] && [ "$(cat "$1")" = "$tree" ]; }
same "$state.pass" && { echo "no changes since checks passed"; exit 0; }
same "$state.accepted" && { echo "no changes since checks were left failing"; exit 0; }

if bash scripts/check.sh > "$state.log" 2>&1 < /dev/null; then
  rm -f "$state.tries" "$state.accepted"; printf '%s' "$tree" > "$state.pass"; echo "Checks passed"; exit 0
fi
rm -f "$state.pass"
echo try >> "$state.tries"
if [ "$(wc -l < "$state.tries")" -ge 3 ]; then
  rm -f "$state.tries"; printf '%s' "$tree" > "$state.accepted"
  echo '{"systemMessage": "scripts/check.sh is still failing after three tries. Run it again before merging."}'
  exit 0
fi
echo "scripts/check.sh failed:" >&2
tail -n 80 "$state.log" | tail -c 8000 >&2
echo "If a check is wrong or you can't reach something, don't work around it. Say what's blocking you." >&2
echo "Checks failed"
exit 2
