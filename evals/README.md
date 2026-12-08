# Evals: is the agent setup getting better or worse?

A task = a repo at a broken commit + a prompt + the repo's tests as the grader.
Solved = all tests pass and no test file was edited.

```
EVAL_LABEL=baseline evals/run.sh                 # run all tasks (or name one)
node evals/compare.mjs --update                  # save this run as the baseline
# ...change a role, prompt, skill or the model...
EVAL_LABEL=reviewer-v2 evals/run.sh && node evals/compare.mjs   # fails if any task got worse
```

Add a task: put an entry in `tasks.json` (repo, optional `ref` = commit before a real fix, prompt, expectTests).
Run them before merging changes to roles/prompts, and nightly (CI later: a labeled-PR workflow that
posts the scorecard and fails on regression).
