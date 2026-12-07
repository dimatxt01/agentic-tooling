# Rolling this out to a team

## Two ways people get it

**1. Through the repo (nothing to install).** After `agents-init` the roles, commands, guard hook and
repo notes are committed in `.claude/` + `AGENTS.md`. Anyone who clones the repo and runs Claude Code
gets the same roles, the same `/plan /investigate /ship ...` commands and the same guardrails.
This is how most of the team uses it.

**2. Personal setup (optional, one command).** For people who want the global working agreement in
every repo, including ones without `.claude/`:
```
git clone git@github.com:<you>/agent-setup.git ~/agent-setup && ~/agent-setup/install.sh
```
It's idempotent and backs up anything it replaces.

## Keeping everyone current
- agent-setup is versioned with git tags (`v1.2.0`). Changes go through PRs like any code.
- Before a change ships: run `evals/run.sh` and compare with the last scorecard. No regressions, no merge.
- In each repo: `agents-init --update .` syncs roles/commands/hook to the latest version
  (it never touches the repo's own CLAUDE.md/AGENTS.md, settings or release config), commit, PR.
  `.claude/agent-setup.version` shows which version a repo is on.
- Next step: a scheduled job that opens that `--update` PR in every repo when a new version is tagged.

## Adoption, not just installation
- One page of "how we work with agents" (the global instructions), not a wiki nobody reads.
- Pair once with each engineer on a real ticket: /plan → implementer → /review → /verify → /ship.
- Measure: % of agent PRs merged without rework, time from ticket to PR, guard hits, eval solve rate.
- Collect failure cases in a shared channel; the good ones become eval tasks.
