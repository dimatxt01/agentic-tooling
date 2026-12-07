---
description: Review, verify, commit and open a draft PR for the current change.
argument-hint: [optional PR title]
---
1. Use the `reviewer` subagent on `git diff`. If there are blocking issues, list them and STOP.
2. Use the `verifier` subagent. If anything fails, STOP and show the failure.
3. Commit on a branch (never main) with a message that states the intent or root cause.
4. Push the branch and open a **draft** PR with `gh pr create --draft` titled "$ARGUMENTS" (or a good title), body:
   - What and why (2-3 lines)
   - How it was verified (commands + results)
   - Risks / not done
Show me the PR link.
