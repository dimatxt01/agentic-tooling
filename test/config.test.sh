#!/usr/bin/env bash
# Fast, free checks that every role, command and skill is well-formed. Runs in CI on every PR.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; fail=0
need() { grep -q "$2" "$1" || { echo "FAIL $1: missing $2"; fail=1; }; }
for f in "$ROOT"/claude/agents/*.md;            do need "$f" '^name:'; need "$f" '^description:'; need "$f" '^tools:'; done
for f in "$ROOT"/claude/commands/*.md;          do [ "$(basename "$f")" = review.md ] || [ "$(basename "$f")" = verify.md ] || need "$f" '^description:'; done
for f in "$ROOT"/claude/skills/*/SKILL.md "$ROOT"/templates/skills/*/SKILL.md;      do need "$f" '^name:'; need "$f" '^description:'; done
for f in "$ROOT"/templates/*.json "$ROOT"/evals/tasks.json; do node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$f" || { echo "FAIL $f: invalid JSON"; fail=1; }; done
bash -n "$ROOT"/install.sh "$ROOT"/bin/agentic "$ROOT"/evals/run.sh "$ROOT"/bin/protect.sh "$ROOT"/templates/check.sh "$ROOT"/claude/hooks/*.sh || fail=1
[ $fail = 0 ] && echo "config OK: $(ls "$ROOT"/claude/agents | wc -l | tr -d ' ') roles, $(ls "$ROOT"/claude/commands | wc -l | tr -d ' ') commands, $(ls -d "$ROOT"/claude/skills/*/ | wc -l | tr -d ' ') skills"
exit $fail
