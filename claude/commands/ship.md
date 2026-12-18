---
description: Review with fresh eyes, verify, commit and open a draft PR for the current change.
argument-hint: [optional PR title]
---
1. Give a fresh `reviewer` subagent only the task and `git diff`, not your reasoning. It reports what it finds,
   following the repo's `REVIEW.md`.
2. Give a second fresh subagent those findings and the code. It checks each finding against the code and
   says which hold up.
3. Fix the findings that hold up. One round only: list the rest in the PR with the reason.
4. Run `scripts/check.sh` (or the `verifier`) and follow `.claude/skills/verify/SKILL.md` if the repo has it.
5. Commit on a branch, never the default one, with a message that states the intent or root cause.
6. Push the branch and open a draft PR with `gh pr create --draft`, titled "$ARGUMENTS" (or a good title).
   The body has: what and why, how it was verified (commands and output), risks, findings not fixed and why,
   and what was not done.

Stop and report if a check still fails after one fix attempt. Otherwise show the PR link.
