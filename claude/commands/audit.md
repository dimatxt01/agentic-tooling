---
description: Hunt for bugs no test covers in existing code (not the diff). No edits.
argument-hint: [path, default src/]
---
Audit: $ARGUMENTS (if empty, audit `src/`)

Use the `reviewer` subagent on that code as it is now, NOT on `git diff`. `/review` checks my change;
this checks the code I inherited. Look for bugs no test covers, in this order:
1. State that lives too long or is shared: module-level variables, caches, objects shared by reference.
2. Anything that could run twice, run out of order, or be lost on a crash or retry.
3. Code that breaks a rule stated in a comment, the README or a type.
4. Error paths: swallowed errors, retries of errors that can't succeed, missing guards on state changes.

For each finding: file:line, a concrete scenario that breaks it, severity, and the failing test that
would prove it. Skip style nits. Then STOP and ask which findings to prove. Do not edit.
Proving one = implementer writes the failing test first, it must go red, only then the fix.
