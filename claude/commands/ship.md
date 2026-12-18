---
description: Review, verify, commit and open a draft PR for the current change.
argument-hint: [optional PR title]
---
1. Use the `reviewer` subagent on `git diff`. Fix the blocking issues it raises.
2. Use the `verifier` subagent. Fix what fails.
3. Commit on a branch (never main) with a message that states the intent or root cause.
4. Push the branch and open a draft PR with `gh pr create --draft`, titled "$ARGUMENTS" (or a good title).
   The body has: what and why, how it was verified (commands and output), risks, and what was not done.

Stop and report if a blocking issue or a failing check is still there after one fix attempt. Otherwise show the PR link.
