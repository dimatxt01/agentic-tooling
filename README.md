# agentic-tooling

One versioned repo for how I (and a team) work with coding agents: a working agreement, roles,
commands, team skills, and guardrails that are enforced by the harness, not by prompts.

## Quick start
```
./install.sh                     # once: links everything into ~/.claude and puts `agentic` on your PATH
agentic init ~/code/my-repo      # per repo: roles, commands, skills, guardrails, repo notes
cd ~/code/my-repo && claude      # then: /plan <task>
```

## The `agentic` command
```
agentic install          personal setup (same as ./install.sh)
agentic init <repo>      set up a repo: never overwrites your files, merges settings
agentic update <repo>    refresh a repo's roles/commands/skills/hooks to the latest version
agentic test             all free checks (what CI runs)
agentic eval [task]      run the agent evals; then `node evals/compare.mjs`
```

## What you get

**Roles** (`claude/agents/`): you talk to one main agent per repo; it delegates.

| Role | Can | Job |
|---|---|---|
| planner | read only | map the code, propose small test-first steps |
| implementer | read, edit, run | one step: failing test, smallest fix, green |
| reviewer | read, run | strict review of every diff, critical paths first |
| verifier | read, run | run checks, report facts |
| releaser | read, run | pin SHA → gates → staging → **your yes** → deploy → check → auto-rollback |

**Commands** (`claude/commands/`): `/plan <task>` · `/investigate <bug>` · `/review` (your diff) · `/audit [path]` (bugs no test covers in existing code) · `/verify` · `/ship` (review → verify → commit → draft PR) · `/delegate <task>` (split into parallel worker specs) · `/retro [N]` (problems that repeat across merged PRs; proposes guards, changes nothing)

**Orchestration** (`claude/orchestrator.md`): how an Orca coordinator (never edits code) and its workers
share this loop. Coordinator: read-only research, one plan, owner OK, one worker per independent step
in its own worktree. Worker: `/plan` → implementer → reviewer → verifier → `/ship`, owns its PR until
green. Release goes to a separate release bot with an explicit owner go per change.

**Skills** (`claude/skills/`): team know-how loaded when relevant: `root-cause-debugging`, `agent-tool-design`, `anti-slop` (vendored, see its `SOURCE.md`).

**Guardrails** (per repo, in `.claude/`):
- `settings.json`: allow tests/diffs, ask before push/install, deny secrets/force-push/publish (deny always wins)
- `hooks/guard.sh`: blocks push to main, force-push, `rm -rf ~`, reading `.env`
- `hooks/critical-paths.sh` + `critical-paths`: any edit to a listed path (payments, auth, infra...) stops and asks a human

**Evals** (`evals/`): run the agent on known bugs, grade with tests, fail on regression. See `evals/README.md`.

## Per repo
Writes `AGENTS.md` + `CLAUDE.md` (repo commands auto-detected, plus an Orchestration pointer) only if missing. Fill in
`.claude/critical-paths` and `.claude/release.md` (incl. the release-bot handoff) per repo.

## Layout
```
install.sh                    personal setup
bin/agentic                   the CLI: install / init / update / test / eval
claude/working-agreement.md   the loop + rules (-> ~/.claude/CLAUDE.md)
claude/orchestrator.md        coordinator + Orca workers (-> ~/.claude/, .claude/)
claude/agents/                5 roles
claude/commands/              8 commands
claude/skills/                3 team skills
claude/hooks/                 guard.sh, critical-paths.sh
templates/                    settings.json, critical-paths, release.md
evals/                        tasks.json, run.sh, compare.mjs, report.mjs
test.sh, test/                free checks (CI runs ./test.sh)
ci/ci.yml                     copy to .github/workflows/
docs/team.md                  team rollout
```
