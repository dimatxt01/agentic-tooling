# agent-setup

My agent workstation in one repo: **herdr** to run many coding agents side by side, **Claude Code**
as the builder, **Grok CLI** as a second-opinion reviewer, and guardrails that are enforced by the
harness, not by prompts.

```
./install.sh          # tools, Node 22, herdr, Claude Code config, dry-run of workspaces
bin/herd-up           # open every project in projects.txt as a herdr workspace
bin/agents-init REPO  # add guardrails (hook, permissions, CLAUDE.md) to a repo
test/guard.test.sh    # prove the guard hook blocks what it should
```

## Why it's built this way

| Problem I hit | What this repo does |
|---|---|
| Every engineer had a different setup; prompts got pasted around | One versioned repo, one install command, re-runnable |
| Agents mixed planning and doing | Roles as subagents: `planner` (read-only) → `implementer` (one step) → `reviewer` (read-only) → `verifier` (facts only) |
| "Don't push to main" in a prompt is a suggestion | A `PreToolUse` hook blocks it (exit 2), plus `permissions.deny` for secrets |
| Losing track of 5 agents in 5 terminals | herdr: one sidebar showing which agent is **working / blocked / done** |
| Same model writing and approving code | Reviewer on a different model (Grok) in its own pane |

## Layout

```
install.sh                  idempotent installer (backs up anything it replaces)
projects.txt                label + path for each project -> one herdr workspace each
bin/herd-up                 creates the workspaces
bin/agents-init             copies templates/ into a repo, never overwrites
claude/CLAUDE.md            my global working agreement (symlinked to ~/.claude)
claude/agents/*.md          planner, implementer, reviewer, verifier subagents
claude/commands/*.md        /verify, /review
claude/hooks/guard.sh       blocks push to main, force-push, rm -rf ~, reading .env
templates/                  per-repo settings.json + CLAUDE.md
test/guard.test.sh          9 cases for the hook
docs/demo.md                how herdr works + a 5-minute walkthrough
```

## What I'd add next
- Measure it: % of agent PRs merged without edits, time from ticket to PR, how often guards fire.
- Eval set for the reviewer: past bugs it should catch.
- Run agents in isolated sandboxes (containers / k8s jobs) with short-lived scoped tokens.
