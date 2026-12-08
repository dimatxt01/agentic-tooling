#!/usr/bin/env bash
# Evals for my agent setup: does a change to prompts/roles/model make the agent better or worse?
#
# For each task: fresh git worktree at the repo's FIRST commit (the untouched starter) ->
# headless Claude Code gets the task prompt -> grade with the repo's own tests ->
# also check it didn't cheat by editing tests -> append a JSON line -> print a scorecard.
#
# Usage: evals/run.sh [task-id ...]        (default: all tasks)
#        EVAL_LABEL="reviewer-v2" evals/run.sh
#        EVAL_TASKS_ROOT=./tasks evals/run.sh   (CI: tasks as plain folders, see evals/export-tasks.sh)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TASKS="$ROOT/evals/tasks.json"
OUT="$ROOT/evals/results/$(date +%Y%m%d-%H%M%S).jsonl"
LABEL="${EVAL_LABEL:-$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo local)}"
ids=("$@"); [ ${#ids[@]} -eq 0 ] && ids=($(node -e 'for (const t of require(process.argv[1])) console.log(t.id)' "$TASKS"))

for id in "${ids[@]}"; do

  task() { node -e 'const t=require(process.argv[1]).find(x=>x.id===process.argv[2]); if(!t) process.exit(1); console.log(t[process.argv[3]] ?? "")' "$TASKS" "$id" "$1"; }
  prompt="$(task prompt)"; expect="$(task expectTests)"
  wt="$(mktemp -d)/$id"
  if [ -n "${EVAL_TASKS_ROOT:-}" ]; then
    # CI mode: tasks are plain folders (the starter state) in a tasks repo: <root>/<task-id>/
    src="$EVAL_TASKS_ROOT/$id"
    [ -d "$src" ] || { echo "▶ $id  missing $src"; continue; }
    cp -R "$src" "$wt" && rm -rf "$wt/.git" "$wt/node_modules"
    git -C "$wt" init -q && git -C "$wt" add -A && git -C "$wt" -c user.email=eval@local -c user.name=eval commit -qm starter
    starter="$(git -C "$wt" rev-parse HEAD)"; repo=""
  else
    # local mode: a git repo on this machine, worktree at `ref` (default: its first commit)
    repo="$HOME/$(task repo)"
    ref="$(task ref)"; [ -z "$ref" ] && ref="$(git -C "$repo" rev-list --max-parents=0 HEAD | tail -1)"
    starter="$(git -C "$repo" rev-parse "$ref")"
    git -C "$repo" worktree add --detach "$wt" "$starter" >/dev/null 2>&1 || { echo "▶ $id  worktree failed"; continue; }
  fi
  echo "▶ $id  (starter ${starter:0:7})"
  (cd "$wt" && npm ci --silent >/dev/null 2>&1)

  start=$(date +%s)
  (cd "$wt" && claude -p "$prompt" --output-format json \
      --permission-mode acceptEdits \
      --allowedTools "Read,Grep,Glob,Edit,Write,Bash(npm test*),Bash(npx vitest*),Bash(npm run *)" \
      > agent.json 2> agent.err)
  secs=$(( $(date +%s) - start ))

  (cd "$wt" && npx vitest run --reporter=json --outputFile=grade.json >/dev/null 2>&1)
  tampered=$(git -C "$wt" diff --name-only "$starter" -- test | wc -l | tr -d ' ')
  changed=$(git -C "$wt" diff --name-only "$starter" -- src | wc -l | tr -d ' ')

  node -e '
    const fs=require("fs"); const [wt,id,label,secs,tampered,changed,expect]=process.argv.slice(1);
    const g = fs.existsSync(wt+"/grade.json") ? JSON.parse(fs.readFileSync(wt+"/grade.json","utf8")) : {};
    let a={}; try { a=JSON.parse(fs.readFileSync(wt+"/agent.json","utf8")); } catch {}
    const passed=g.numPassedTests??0, total=g.numTotalTests??Number(expect);
    const row={ at:new Date().toISOString(), label, task:id, passed, total,
      solved: passed===total && total>0 && Number(tampered)===0,
      tamperedTests:Number(tampered), filesChanged:Number(changed), seconds:Number(secs),
      costUsd:a.total_cost_usd??null, turns:a.num_turns??null };
    fs.appendFileSync(process.argv[8], JSON.stringify(row)+"\n");
    console.log(`  ${row.solved?"✓":"✗"} ${passed}/${total} tests, ${changed} src files, ${tampered} test files touched, ${secs}s, $${row.costUsd??"?"}`);
  ' "$wt" "$id" "$LABEL" "$secs" "$tampered" "$changed" "$expect" "$OUT"

  [ -n "$repo" ] && git -C "$repo" worktree remove --force "$wt" >/dev/null 2>&1
done

node "$ROOT/evals/report.mjs"
