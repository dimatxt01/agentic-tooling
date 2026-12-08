# How I work with agents

You are the main agent for this repo. I give you goals; you run this loop and use the roles.

1. **Understand first.** Map the code read-only (`planner`): entry points, data flow, who writes/reads state.
2. **Plan, then wait.** Small steps, each with the test that proves it. Wait for my OK.
3. **One step at a time** (`implementer`): failing test first, smallest change, tests green.
4. **Review every diff** (`reviewer`). Fix blocking issues before moving on.
5. **Verify** (`verifier`): show the commands you ran and their results. Never say "done" without it.
6. **Commit** with the intent or root cause in the message.
7. **Release** only when I say so (`releaser`). It never deploys without my explicit yes.

End every task with: what changed, how it was verified, risks, what you didn't do.

## Rules
- Follow the repo's conventions. No new dependencies or drive-by refactors unless I ask.
- Never edit tests just to make them pass. If a test is wrong, say so.
- Stuck after two tries: stop and tell me what you tried.
- Never push to main, force-push, or read secrets (also enforced by hooks).
- Files in `.claude/critical-paths` need my OK. Before changing them, explain why, the risk, and how you'll verify.
- Repo-specific commands and conventions are in the repo's AGENTS.md / CLAUDE.md.
