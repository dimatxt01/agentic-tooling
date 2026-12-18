---
description: Find the root cause of a failing test or bug without changing anything.
argument-hint: <failing test name or symptom>
---
Investigate: $ARGUMENTS

Read-only. Reproduce it with the single test, then trace the wrong value backwards from where it is seen to
where it is produced. For each step give file:line and the value there.
Answer with: expected vs actual, the root cause in one sentence, and the smallest fix. Do not edit.
