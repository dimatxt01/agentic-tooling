# agent-setup

My agent workstation in one repo: **herdr** to run many coding agents side by side, **Claude Code**
as the builder, **Grok CLI** as a second-opinion reviewer, and guardrails that are enforced by the
harness, not by prompts.

```
./install.sh          # tools, Node 22, herdr, global Claude Code config (working agreement + roles)
bin/agents-init REPO  # set up a repo: AGENTS.md, roles, commands, guard hook, release config
bin/agents-init --update REPO  # sync roles/commands/hook to the latest version
evals/run.sh          # run the agent on known tasks, grade with tests, compare to the last run
test/guard.test.sh    # prove the guard hook blocks what it should
bin/herd-up           # (herdr) open every project in projects.txt as a workspace
```

## Roles: one agent per project
You talk to **one** agent per project: the **master** (your Claude Code session). It runs the loop and
delegates:

| Role | Who | Does |
|---|---|---|
| Master | your session (`global-instructions.md`) | takes goals, plans with you, delegates, reports |
| Manager | the master in `/parallel` mode | splits work into workstreams, one git worktree each, merges |
| Workers | `implementer` | one step, test first, in its own worktree when parallel |
| Reviewer | `reviewer` (+ Grok in another pane for a second model) | read-only strict review of every diff |
| Verifier | `verifier` | runs checks, reports facts |
| Releaser | `releaser` | ships with a human approval gate and auto-rollback |

## Commands
`/plan <task>` · `/investigate <bug>` · `/parallel <task>` · `/review` · `/verify` · `/ship` (review → verify → commit → draft PR) · `/handoff` (note for the next agent or teammate)

## Two levels
- **Global (`~/.claude`, via install.sh):** how every agent session works: orchestrator loop + roles.
- **Per repo (`.claude/`, via agents-init):** the same roles committed with the repo so the whole team
  gets them, plus the guard hook, deny rules, repo commands in CLAUDE.md, and release config.

## Why it's built this way

| Problem I hit | What this repo does |
|---|---|
| Every engineer had a different setup; prompts got pasted around | One versioned repo, one install command, re-runnable |
| Agents mixed planning and doing | Roles as subagents: `planner` (read-only) → `implementer` (one step) → `reviewer` (read-only) → `verifier` (facts only) |
| "Don't push to main" in a prompt is a suggestion | A `PreToolUse` hook blocks it (exit 2), plus `permissions.deny` for secrets |
| Losing track of 5 agents in 5 terminals | herdr: one sidebar showing which agent is **working / blocked / done** |
| Same model writing and approving code | Reviewer on a different model (Grok) in its own pane |
| "Did my prompt change make it better?" was a guess | `evals/`: fixed tasks with known answers, graded by tests, cheating (editing tests) detected, scorecard vs last run |
| Releases depended on someone remembering the steps | `releaser` role: pin SHA, gate, changelog, staging + smoke, **human approval**, deploy, post-deploy check, auto-rollback |

## Layout

```
install.sh                  idempotent installer (backs up anything it replaces)
projects.txt                label + path for each project -> one herdr workspace each
bin/herd-up                 creates the workspaces
bin/agents-init             copies templates/ into a repo, never overwrites
claude/global-instructions.md   orchestrator loop + rules (symlinked to ~/.claude/CLAUDE.md)
claude/agents/*.md          planner, implementer, reviewer, verifier, releaser
claude/commands/*.md        /verify, /review
claude/hooks/guard.sh       blocks push to main, force-push, rm -rf ~, reading .env
templates/                  per-repo settings.json (merged, never overwritten) + release.md
evals/                      tasks.json, run.sh, report.mjs, results/
test/guard.test.sh          9 cases for the hook
docs/demo.md                how herdr works + a 5-minute walkthrough
docs/team.md                rolling it out: install, versioning, updates, adoption metrics
```

## What I'd add next
- Hidden eval tests the agent never sees; tasks from real past incidents; nightly eval runs.
- Production metrics: % of agent PRs merged without edits, time from ticket to PR, how often guards fire.
- Run agents in isolated sandboxes (containers / k8s jobs) with short-lived scoped tokens.
# agentic-tooling
