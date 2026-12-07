# How I work with agents (global)

## Loop
1. **Understand before editing.** Map the repo read-only first: entry points, data flow, how tests run.
2. **Plan, then wait.** Propose the smallest vertical slice and the files you'll touch. Wait for my OK on anything non-trivial.
3. **Tests first** for bugs and invariants. A fix without a failing test that now passes isn't done.
4. **Small diffs.** One idea per change. No drive-by refactors, no new dependencies unless I ask.
5. **Verify, then report.** Run typecheck and tests. Say exactly what you ran and what passed. Never claim "done" without it.

## Rules
- Follow the repo's existing conventions over your own preferences.
- Never push to main, never force-push, never read secrets. (Enforced by hooks too.)
- If you're stuck after two tries on the same thing, stop and tell me what you tried.
- Name risks and things you deliberately didn't do.

## Roles (subagents)
- `planner`: read-only, writes the plan.
- `implementer`: makes one planned step.
- `reviewer`: read-only, reviews the diff like a strict senior engineer.
- `verifier`: runs checks and reports facts only.
