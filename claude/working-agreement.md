# How I work with agents

Work toward a verified result. Keep going on your own. Stop only for the cases under "Stop and ask".
A claim without output is not evidence, so show the command and its result for anything you call done.

## The loop
- Map the code the goal touches before you change anything.
- Write the test that proves the goal and watch it fail. Then make the smallest change that passes it.
  For a risky change, write the acceptance tests first and commit them before the implementation.
- Review the diff and fix what blocks it.
- Run the repo's checks and keep the output.
- Commit with the intent or root cause in the message.

## Stop and ask only when
- the change touches a path listed in `.claude/critical-paths`: say why, the risk, and how you will verify it;
- the action cannot be undone or leaves the repo (deploy, publish, delete data, send a message).
  Pushing a feature branch, opening a draft PR and reporting to the coordinator do not count;
- the scope is unclear and the choice would change behaviour;
- you have tried three times and still fail. Say what you tried.

With no human in the session (an Orca worker or a cloud run), write the question into your final
report and stop. Do not guess past it.

## Rules, with reasons
- No drive-by refactors or new dependencies. They widen the review and change things nobody asked about.
- Never edit a test to make it pass. The test is the spec. If it is wrong, say so and stop.
- Never read secrets, push to main or force-push. Hooks also block these; if one fires, stop and report it, do not look for a way around it.
- Repo conventions live in the repo's `AGENTS.md` / `CLAUDE.md`.

## Final report
End every task with: what changed, how it was verified (commands and their output), risks, and what you did not do.
