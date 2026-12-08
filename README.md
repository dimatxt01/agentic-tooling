# agent-setup

One versioned repo for how I (and a team) work with coding agents: a working agreement, roles,
commands, team skills, and guardrails that are enforced by the harness, not by prompts.

## Quick start
```
./install.sh                      # personal: link everything into ~/.claude
bin/agents-init ~/code/my-repo    # per repo: roles, commands, skills, guardrails, repo notes
cd ~/code/my-repo && claude       # then: /plan <task>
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

**Commands** (`claude/commands/`): `/plan <task>` · `/investigate <bug>` · `/review` · `/verify` · `/ship` (review → verify → commit → draft PR)

**Skills** (`claude/skills/`): team know-how loaded when relevant: `root-cause-debugging`, `agent-tool-design`.

**Guardrails** (per repo, in `.claude/`):
- `settings.json`: allow tests/diffs, ask before push/install, deny secrets/force-push/publish (deny always wins)
- `hooks/guard.sh`: blocks push to main, force-push, `rm -rf ~`, reading `.env`
- `hooks/critical-paths.sh` + `critical-paths`: any edit to a listed path (payments, auth, infra...) stops and asks a human

**Evals** (`evals/`): run the agent on known bugs, grade with tests, fail on regression. See `evals/README.md`.

## agents-init
```
bin/agents-init <repo>            # first time: never overwrites your files, merges settings
bin/agents-init --update <repo>   # refresh roles/commands/skills/hooks to the latest version
```
Writes `AGENTS.md` + `CLAUDE.md` (repo commands auto-detected) only if missing. Fill in
`.claude/critical-paths` and `.claude/release.md` per repo.

## Layout
```
install.sh                    personal setup
bin/agents-init               repo setup / update
claude/working-agreement.md   the loop + rules (-> ~/.claude/CLAUDE.md)
claude/agents/                5 roles
claude/commands/              5 commands
claude/skills/                2 team skills
claude/hooks/                 guard.sh, critical-paths.sh
templates/                    settings.json, critical-paths, release.md
evals/                        tasks.json, run.sh, compare.mjs, report.mjs
test.sh, test/                free checks (CI runs ./test.sh)
ci/ci.yml                     copy to .github/workflows/
docs/team.md                  team rollout
```
