---
name: root-cause-debugging
description: How our team finds the root cause of a failing test or production bug before changing code. Use whenever investigating a bug, a failing test, flaky behavior, or an incident.
---
# Root-cause debugging

1. **Reproduce** with the smallest command (run only the failing test). Write down expected vs actual.
2. **Read the clue.** The difference between expected and actual tells you the bug family:
   one extra call = off-by-one; never finishes = loop/promise that never settles; old value wins = ordering;
   happened twice = dedupe/idempotency; works until restart = state not persisted.
3. **Trace the wrong value backwards** from where it's observed to where it's produced. Note file:line per hop.
4. **Ask the six questions** on the code path:
   - Count the loop by hand, on every path (continue/break/return included).
   - Who actually stops the work? (timeouts must abort, not just stop waiting)
   - Is this key/ID the same on every retry and every worker?
   - What survives a crash? (state in memory vs in the log/DB)
   - What grows forever / who shares this? (module-level state)
   - Is this return value checked? (offer(), write(), send())
5. **Root cause in one sentence**, then the smallest fix, then a test that fails without it.
6. Commit message = the root-cause sentence.
