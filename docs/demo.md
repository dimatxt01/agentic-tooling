# herdr in 2 minutes, and my demo

## What herdr is
A terminal multiplexer (like tmux) built for coding agents. It's one app that holds all my agent
terminals, keeps them alive when I close the window, and **knows what each agent is doing**: it reads
the foreground process and screen of each pane and shows a state in the sidebar:

- **working**: the agent is busy
- **blocked**: it's waiting for me (a permission prompt or a question)
- **done**: it finished in the background and I haven't looked yet
- **idle**

So instead of checking 5 terminals, I look at one sidebar and go where I'm needed.

## Concepts
| herdr | Meaning | Example |
|---|---|---|
| Workspace | one per project/repo | `truering` |
| Tab | a layout inside a workspace | `agents`, `dev` |
| Pane | a real terminal | Claude Code in one, Grok in another, `npm test --watch` in a third |
| Agent | a recognized agent running in a pane | `claude`, `grok` |

## Keys (prefix `ctrl+b`, then)
`v` split right · `-` split down · `c` new tab · `n`/`p` next/prev tab · `w` switch workspace ·
`z` zoom pane · `q` detach · `?` all bindings. Mouse works too.
(Check `?` on your version; bindings can differ.)

## Useful CLI (it prints JSON, so agents can drive it too)
```
herdr workspace create --cwd ~/Documents/truering --label truering
herdr pane run   <pane-id> "npm test"
herdr pane read  <pane-id> --lines 120
herdr agent wait <name> --until blocked
```
Check `herdr --help`: flags may differ by version.

---

## 5-minute walkthrough for the interview

1. **The repo (30s).** Open README. "One versioned repo, one install. Roles, guardrails, tests for the guardrails."
2. **herdr (1 min).** Run `herdr`. Show the sidebar with truering / leadcircuit / readmaxxing workspaces.
   "Each project is a workspace. I glance at the sidebar to see which agent is blocked on me."
3. **Builder + reviewer (1.5 min).** In one workspace: left pane Claude Code, right pane Grok.
   "Claude plans with the read-only planner, implements one step, then a different model reviews the diff.
   The agent that wrote the code never approves it."
4. **Guardrail (1 min).** Ask Claude to `git push origin main`. The hook blocks it with a clear message.
   "This is enforced by the harness. A prompt is a suggestion; a hook is a rule." Show `test/guard.test.sh` passing.
5. **Close (30s).** "Next I'd measure it: merge-without-edit rate, time to PR, how often guards fire."

### In the live coding part
Same flow, visible on screen: `planner` first (say what it found and verify it), small steps with tests,
`/review` before each commit, `/verify` at the end.
