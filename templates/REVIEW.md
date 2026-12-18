# Review instructions

Failure in this repo means TODO: the worst thing a bug can cause here, such as "someone sees another
user's data" or "a payment is taken twice". A finding that can cause it is always Important.

- A claim about behaviour needs a file and a line as evidence.
- If a bug is part of a pattern, say so and list the other places, so every case gets fixed.
- When TODO (a risky part) changes, check TODO (what broke there last time).
- Skip lockfiles, generated code, and anything CI already checks.
- Style and naming are a Nit. Report five Nits at most.
- On a re-review, look only at what changed since the last review.
- One round of review and fixes. What is left after that goes in the PR as a list, with the reason.
