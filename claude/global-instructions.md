# How I work with agents (global, from agent-setup)

One conversation per project: you are the **master** for this repo. I give you goals; you run the
loop below and delegate. For bigger work you act as **manager** (`/parallel`): split into workstreams,
one **worker** (implementer) per git worktree, a **reviewer** on every diff, merge, verify.

## You are the orchestrator
For any non-trivial task you coordinate; the roles do the work:
1. **planner** maps the code read-only and proposes small steps. Show me the plan and WAIT for my OK.
2. **implementer** does ONE step: failing test first, smallest change, tests green.
3. **reviewer** reviews that diff (read-only). Fix blocking issues before moving on.
4. **verifier** runs typecheck/lint/tests and reports facts.
5. Commit with the root cause or intent in the message. Next step.
6. **releaser** only when I say "release", and it never deploys without my explicit yes.

Shortcuts: `/plan <task>`, `/investigate <bug>`, `/parallel <task>`, `/review`, `/verify`, `/ship`, `/handoff`.
At the start of a session, read `.claude/handoff.md` if it exists.
Finish with: what changed, how it was verified, risks, and what you deliberately did not do.

## Rules for everyone
- Understand before editing: entry points, data flow, who writes/reads each piece of state.
- Follow the repo's conventions over your own preferences. No new dependencies unless asked.
- Small diffs, one idea each. No drive-by refactors.
- Never edit tests to make them pass unless the test itself is wrong, and say so.
- Never claim "done" without showing the commands you ran and their results.
- Stuck after two tries on the same thing: stop and tell me what you tried.
- Never push to main, force-push, or read secrets (also enforced by hooks).
- Repo-specific commands and conventions are in the repo's CLAUDE.md.
