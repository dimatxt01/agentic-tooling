---
description: Find problems that came up in two or more of the last merged PRs, and propose a guard for each. Changes nothing.
argument-hint: [number of PRs, default 50]
---
Look back over the last N merged PRs in this repo, where N is $ARGUMENTS, or 50 if that is empty. Run this locally: `gh` does not work in cloud sessions.

- List them with `gh pr list --state merged --limit N`.
- For each, read its review comments (`gh api repos/{owner}/{repo}/pulls/<n>/comments`) and its reviews.
- Find reverts (PRs titled "Revert ...") and the PRs they undo.

Group the problems by cause, not by wording. Keep the causes that show up in two or more PRs; a single
occurrence is noise.

For each kept cause, skip it if an existing test, lint rule, CI check or REVIEW.md line already covers it.
For the rest, propose the smallest guard that would have caught it: a test (file and case), a lint rule, or
one REVIEW.md line when neither can catch it. Link the PRs.

Change nothing: no edits, no commits, no PRs. Output the list.
