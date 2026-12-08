# Using this as a team

**Most people install nothing.** A repo set up with `agentic init` carries the roles, commands, skills
and guardrails in `.claude/`. Clone it, run `claude`, start with `/plan <ticket>`.

**Personal setup (optional):** `git clone <agentic-tooling> && ./install.sh` gives you the working agreement in every repo.

**Updating:** improve agentic-tooling through a PR (CI runs `./test.sh`; for role/prompt changes also run
`evals/run.sh` and `node evals/compare.mjs`). Merge, tag a version. Then per repo:
`agentic update .` and open a PR. Personal setups update with `git pull`.

**Adopting:** pair once with each engineer on a real ticket using /plan → /investigate → /ship.
Track: agent PRs merged without rework, time to PR, how often guardrails fire, eval solve rate.
