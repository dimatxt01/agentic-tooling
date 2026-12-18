---
description: Split a task into independent steps with a worker spec for each. No edits.
argument-hint: <task>
---
Task: $ARGUMENTS

Follow `.claude/orchestrator.md` (or `~/.claude/orchestrator.md`). Use read-only `planner` subagents
to map the code; run them in parallel when the questions are independent. Then return:

1. Goal in 2 lines and what "done" means for the whole task.
2. Steps, each small enough for one worker and one PR. Say which run in parallel and which wait
   for another step (and which one).
3. For each step, a worker spec:
   - **Goal**: one sentence.
   - **Files**: the files it may change.
   - **Proof**: the failing test that proves it.
   - **Critical paths**: any `.claude/critical-paths` entries it touches, or "none".
   - **Done means**: draft PR open, checks green, review asks answered, test output reported.

Steps that touch critical paths need the owner's OK before dispatch. Then STOP and wait for my OK.
