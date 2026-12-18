<!-- agentic-tooling template -->
# agentic-tooling: notes for agents

The working agreement and roles (planner, implementer, reviewer, verifier, releaser) come from
agentic-tooling (global ~/.claude and this repo's .claude/). This file is only what's specific to THIS repo.

## Commands
- (no package.json scripts found: add your commands)

## Layout
- `bin/`
- `ci/`
- `claude/`
- `docs/`
- `evals/`
- `templates/`
- `test/`

## Conventions
<!-- error handling style, where state lives, naming, test style: fill in as you learn the repo -->

## Don't touch
<!-- generated files, migrations, vendored code -->

## Orchestration
Working with a coordinator and Orca workers: see `.claude/orchestrator.md`. Split tasks with `/delegate <task>`.
