---
description: Split a task into independent workstreams, each in its own git worktree, run them in parallel, review each, merge.
argument-hint: <the bigger task>
---
Task: $ARGUMENTS

You are the manager for this task.
1. Use the `planner` to split it into independent workstreams (no shared files). If they aren't truly
   independent, say so and do them sequentially instead. Show me the split and WAIT for my OK.
2. For each workstream: `git worktree add ../<repo>-<stream> -b <stream>`; run the `implementer`
   in that worktree (launch independent workstreams in parallel).
3. Run the `reviewer` on each worktree's diff; fix blocking issues in that worktree.
4. Merge the branches one at a time into the feature branch, run the `verifier` after each merge.
5. Remove the worktrees. Report per workstream: what changed, verification, risks.
