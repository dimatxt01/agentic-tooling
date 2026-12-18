---
description: Find the root cause of a failing test or bug without changing anything.
argument-hint: <failing test name or symptom>
---
Investigate: $ARGUMENTS

Read-only. Reproduce it (run the single test), then trace the wrong value backwards from where it's
observed to where it's produced. For each hop give file:line and what the value is there.
Answer with: expected vs actual, the root cause in one sentence, and the smallest fix. Do not edit.
