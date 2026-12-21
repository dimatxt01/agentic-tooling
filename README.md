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
agentic protect <repo>   print branch protection for the default branch; --apply runs it via gh
agentic install --personal-settings [--sandbox]   opt-in: diff for ~/.claude/settings.json, written only on "y"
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
- `settings.json`: allow tests/diffs, ask before push/install. Deny secrets, discarding work (`reset --hard`, `clean`, `checkout --`, `restore`, `stash drop`), merging, force-push and publish. Deny edits to the hooks, the settings, `scripts/check.sh` and `tests/acceptance/`, the files that decide what passes (deny always wins)
- `hooks/guard.sh`: blocks push to main, force-push, `rm -rf ~`, reading `.env`
- `hooks/critical-paths.sh` + `critical-paths`: any edit to a listed path (payments, auth, infra...) stops and asks a human
- `.github/CODEOWNERS` (written by init if missing): `.claude/`, `.github/`, `scripts/check.sh`, `tests/acceptance/`, `REVIEW.md` and the critical paths. Replace `@OWNER`
- `ci/ci.yml`: one job named `check` that runs `scripts/check.sh` on every PR, with no deploy secrets. `agentic protect` requires it by name

**Checks and review** (per repo; the repo owns these files, init and update never overwrite them):
- `scripts/check.sh`: typecheck, lint and unit tests for the detected stack (Node with npm/pnpm/yarn/bun, Expo/React Native, iOS, Android, other Gradle builds via `gradlew check`, Python, Go, Rust), installing dependencies only when missing. Test scripts in watch mode get watching turned off. It lists what failed and exits non-zero. Slow checks (e2e, screenshots, simulators) stay in CI. Fill in any `TODO` it prints. A `TODO` is a warning, but in CI (`GITHUB_ACTIONS=true`) a check.sh that ran no check at all fails with "fill in scripts/check.sh".
- `hooks/agentic-on-stop.sh` (Stop hook, managed; a repo's own `on-stop.sh` is left alone, and when a repo Stop hook that blocks on `scripts/check.sh` already exists, init and update skip this hook and its settings entry and say so; an earlier duplicate is reported, never deleted): the agent can't finish a turn while `scripts/check.sh` fails. It gets the last 80 lines and is told to say what blocks it rather than work around a check. After three failures in a row it may stop, with a warning, and it then skips until the tree changes. It also skips when nothing changed since the last pass. It runs on your machine, outside any sandbox. `AGENTIC_STOP_CHECKS=0` turns it off. Its 300 s timeout ends the hook without blocking the agent, so keep check.sh fast.
- `.claude/skills/verify/SKILL.md`: how to run the app headless with test data and exercise a change, with hints for web, API and mobile. Fill in the exact commands. `/verify` and `/ship` follow it.
- `REVIEW.md`: what failure means in this repo, evidence rules, nit cap, one round. The `reviewer` reads it from the default branch, so a PR can't change its own review rules.
- Acceptance tests go in `tests/acceptance/`. Commit them before the implementation; the deny rules and CODEOWNERS lock them.

### What the guardrails don't cover
- The local rules are not complete without `agentic protect --apply`. The deny rules and the guard hook only see the agent's command text; branch protection is what makes GitHub itself refuse a direct push to the default branch.
- The Bash secrets check is partial: it only sees command text. The opt-in sandbox (`--sandbox`, below) is the real fix, because the OS then blocks what any spawned process reads.
- CODEOWNERS is written once. Critical paths you add to `.claude/critical-paths` later must be added to `.github/CODEOWNERS` by hand.
- Require the `check` job in branch protection only once the repo has `scripts/check.sh` (`agentic update` adds it); until then the job fails on every PR.
- Bash rules match the command text only. `git checkout -- .` is denied, but `git checkout .` and `sh -c '...'` are not; those go to auto mode's classifier and the guard hook.
- A Read rule covers `cat .env` because the command names the file. `grep -r`, `source .env`, a glob like `.env*`, or a script that opens the file get past it. The guard hook catches some of these, not all.
- `Read(.env)` matches in every folder; `Read(/.env)` only at the root. `Read(.env.*)` covers `.env.production` and the like.
- Edit rules stop the Edit tool, not a shell write such as `sed -i`. CODEOWNERS and the required CI job are what stop a changed check from merging.
- `git push` asks in the repo settings. In a cloud session that means waiting for you, so if you run cloud sessions, move it to your own settings.
- Project threads in the cloud do not load the repo's deny rules or hooks. There, CI and branch protection are the guard.

### Personal settings (opt-in)
`agentic install --personal-settings` proposes changes to `~/.claude/settings.json`, shows the diff and writes only on "y", keeping a backup. It sets:
- auto mode as the default (never `bypassPermissions`);
- `autoMode` lists that keep `"$defaults"`, with your GitHub orgs as trusted (`AGENTIC_GITHUB_ORGS=org1,org2`, or replace the placeholder);
- production deploys, database migrations and production data writes only on explicit request;
- no code sent to third-party services;
- no reading `~/.ssh` or `~/.aws`.

Add `--sandbox` to also turn on the OS sandbox for shell commands (strict: no unsandboxed retries, fail if unavailable).
Git over SSH stops working because keys are blocked, so push yourself or use HTTPS with a repo-scoped token. Try it for
one session first: `claude --settings templates/sandbox-settings.json`. It is not a security boundary.

**Evals** (`evals/`): run the agent on known bugs, grade with tests, fail on regression. See `evals/README.md`.

## Per repo
Writes `AGENTS.md` + `CLAUDE.md` (repo commands auto-detected, plus an Orchestration pointer) only if missing. Fill in
`.claude/critical-paths` and `.claude/release.md` (incl. the release-bot handoff) per repo.

## Layout
```
install.sh                    personal setup
bin/agentic                   the CLI: install / init / update / protect / test / eval
claude/working-agreement.md   the loop + rules (-> ~/.claude/CLAUDE.md)
claude/orchestrator.md        coordinator + Orca workers (-> ~/.claude/, .claude/)
claude/agents/                5 roles
claude/commands/              8 commands
claude/skills/                3 team skills
claude/hooks/                 guard.sh, critical-paths.sh, agentic-on-stop.sh
templates/                    settings.json, critical-paths, release.md, CODEOWNERS, check.sh, REVIEW.md, skills/verify, personal and sandbox settings
evals/                        tasks.json, run.sh, compare.mjs, report.mjs
test.sh, test/                free checks (CI runs ./test.sh)
ci/ci.yml                     copy to .github/workflows/
docs/team.md                  team rollout
```
