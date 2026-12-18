---
description: Split a task into independent steps, each with a worker brief. No edits.
argument-hint: <task>
---
Task: $ARGUMENTS

Follow `.claude/orchestrator.md` (or `~/.claude/orchestrator.md`). Use read-only `planner` subagents to map
the code, in parallel when the questions are independent. Then return:

1. The goal in two lines and what "done" means for the whole task.
2. The steps, each small enough for one worker and one PR. Say which run in parallel, and which wait for
   another step (name it). Never put two steps on the same files in parallel.
3. A brief for each step:
   - **Goal**: one sentence.
   - **Files**: the files it may change.
   - **Proof**: the check that shows it is done.
   - **Decided already**: any choice the worker must not reopen, or "none".
   - **Critical paths**: any `.claude/critical-paths` entry it touches, or "none".

If a step touches a critical path or cannot be undone, stop and wait for the owner's OK. Otherwise go ahead
and report what you dispatched.
