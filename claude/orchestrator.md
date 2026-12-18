# Orchestrating with Orca

A coordinator (an Orca "chief of staff") splits work and starts workers. Each worker does one piece
and follows the working agreement.

## Coordinator
- Does not edit code. Plans, dispatches, and reports to the owner.
- A brief says what to do and what the worker cannot know: the goal, the files it may touch, the
  check that proves it is done, and any decision already made. The rest lives in the repo
  (`AGENTS.md`, the code, the tests), so leave it out.
- At most 3 workers at once. Never two on the same files: their edits collide.
- One heavy run at a time on a shared machine (browser, simulator, full test suite, dev server).
  Several at once exhaust its memory.
- Owner OK only for critical paths, irreversible actions, and production changes. For a critical path,
  the ask says why, the risk, and how you will verify it. For anything else, decide and say what you decided.
- Long or heavy work goes to a cloud session when the account has one. It keeps running with the laptop closed.
- A report that has no check output goes back to the worker.

## Worker
- One step, one worktree, one PR.
- Stop the servers, browsers and background runs you started before you report.
- Report with `worker_done`: PR link, check output, risks, and what was not done.
- Stay with the PR until its checks pass and review comments are answered.

## Review
A `reviewer` that sees only the diff, not the worker's reasoning. Critical paths also get the repo's
own reviewer agents, if it has any.

## Release
The coordinator never releases. Release is a separate step that needs the owner's yes for each change (see `releaser`).
