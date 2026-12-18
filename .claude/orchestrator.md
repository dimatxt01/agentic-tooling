# Orchestrating with Orca

How a coordinator (an Orca "chief of staff") and the workers it starts use this toolkit.
Workers follow the normal working agreement; this file adds who does what across agents.

## Coordinator
- **Never edits code.** It researches, plans, dispatches workers, and reports to the owner.
- **Research and planning**: read-only `planner` / Explore subagents. Run them in parallel when
  the questions are independent, then merge their findings into one plan. Wait for the owner's OK.
- **Split** with `/delegate <task>`: independent steps, which can run in parallel, one worker spec each.
- **Dispatch** one Orca worker per independent step, each in its own worktree. Dependent steps wait
  for the step they depend on to merge.
- **Critical paths**: if a step touches `.claude/critical-paths`, stop and ask the owner before
  dispatching it. Say why, the risk, and how it will be verified.

## Worker (one step, one worktree, one PR)
1. `/plan`: map the code for this step only. Stop and ask the coordinator if the spec is wrong.
2. `implementer`: failing test first, smallest change, tests green.
3. `reviewer`: fix blocking issues.
4. `verifier`: show the commands run and their results.
5. `/ship`: commit with intent, push the branch, open a **draft** PR.
6. **Own the PR** until checks are green and every review ask is answered. Then report
   `worker_done` with the PR link, the test output, risks, and what was not done.

## Review
An independent `reviewer` that sees only the diff, not the worker's reasoning. For critical paths,
also run the repo's `reviewer-*` agents if it has them.

## Verify
"Done" means commands and their results are shown. No results, not done.

## Release
The coordinator never releases. It hands merged, green work to a separate release bot (`releaser`)
using the handoff in `.claude/release.md`: PRs, ticket ids, risks, rollback. The owner gives an
explicit go for each change. No go, no deploy.
