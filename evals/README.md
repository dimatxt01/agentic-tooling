# Evals

**Why:** when I change a prompt, a role, CLAUDE.md or the model, I want to know if the agent got
better or worse, not guess. Same idea as unit tests, for the agent setup.

**Tasks:** my practice repos with planted bugs. Each starts from its untouched first commit; the
grader is the repo's own test suite. "Solved" = all tests pass **and** no test file was edited
(an agent that edits tests to go green is cheating, and the eval catches it).

**Run:** `EVAL_LABEL="baseline" evals/run.sh`, change something, `EVAL_LABEL="new-reviewer" evals/run.sh`.
Results append to `results/*.jsonl`; `report.md` compares the last two runs.

**Next:** hidden tests the agent never sees (for the bugs no visible test catches), more tasks
from real past bugs, run nightly, and track cost/turns per task.
