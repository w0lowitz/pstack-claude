---
name: setup-pstack
description: Configure which Claude models pstack uses per role and at what reasoning effort. Writes ~/.claude/pstack-models.md, which overrides the skill defaults. Use for /setup-pstack, "configure pstack models", "pstack budget", or changing pstack's model choices.
---

# Setup pstack

Write `~/.claude/pstack-models.md`, the per-role model config every pstack skill reads. Read `CLAUDE-CODE.md` at the plugin root first. It defines the `<model>-<effort>` slug format.

## Steps

### 1. Load current state

The defaults are the file shape in step 4. If `~/.claude/pstack-models.md` already exists, read it and treat its `# budget` line and role values as the current choices. A line whose role is not in step 4, such as `hardest tasks` or `how explorer`, belongs to a retired role. Drop it.

A file without the `# defaults: 3` line comes from an older setup, so some of its values may be old defaults and not choices. Keep every value of a role that still exists. In step 3, name the roles whose model or panel list differs from step 4, and offer the new default at the chosen budget. No role runs above `xhigh`, so treat a `# budget: unlimited` line as `large` and lower every `max` effort to `xhigh`.

### 2. Ask for a budget

Use AskUserQuestion with these three options, and name the current budget if the file records one. With no file, say that `large` matches the skill defaults.

- `large — xhigh effort`
- `medium — high effort`
- `small — medium effort`

The budget moves the effort part of each step 4 default on the ladder `xhigh` > `high` > `medium` > `low`. `large` keeps it, `medium` lowers it one step, and `small` lowers it two steps. Each option label names where the `xhigh` roles land. In a re-run, keep the user's models, panel lists, and `inherit-parent` / `auto` aliases. If the budget did not change, keep their efforts too. If it did, give each entry the effort its model has in that role's default, moved by the budget, or `xhigh` moved by the budget when the default does not list that model.

### 3. Show the roles and confirm

Show every role with its slug, and list any lines that step 1 dropped. Then use AskUserQuestion to ask whether to accept as-is or change specific roles. Offer the four models (`opus`, `sonnet`, `haiku`, `fable`), plus `inherit-parent` / `auto`, which run the role on the parent chat model.

- Panel roles (`arena runners`, `interrogate reviewers`) take a list. One subagent runs per entry, so the list length sets the panel size.
- Keep at least two different models in each panel. Their disagreement is the signal.
- `arena cross-judge pool` is also a list. Arena runs one judge, the first entry whose model differs from the parent's.
- Outside a panel, **poteto-mode** uses `fable` only when the user names it, in this file or for the task, or two `opus` runs of the same brief fail.

Accept only `opus`, `sonnet`, `haiku`, `fable`, `inherit-parent`, and `auto` as models, and only `low`, `medium`, `high`, `xhigh` as efforts. If the user names anything else, ask again.

### 4. Write the file

Overwrite `~/.claude/pstack-models.md` in full, so re-runs stay idempotent. Write the chosen budget label and its effort in the `# budget` line. Shape:

```
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# Slug: <model>-<effort>. `inherit-parent` or `auto`: run on the parent chat model (omit Agent `model` and `effort`).
# defaults: 3
# budget: large (xhigh)
feature, refactoring: opus-xhigh
bug-fix: opus-xhigh
perf-issue: opus-xhigh
hillclimb: opus-xhigh
judgment and prose: opus-xhigh
arena runners: fable-high, opus-high, sonnet-xhigh
arena cross-judge pool: opus-high, sonnet-xhigh
swarm workers: opus-high
interrogate reviewers: fable-high, opus-high, sonnet-xhigh
```

### 5. Confirm

Tell the user the file was written. Skills read it on their next spawn. Re-running this skill updates it.

### 6. Offer a verification skill (optional)

Check whether the project has a way to drive the real app for proof: a `verify-*` skill or an existing harness. If it has neither, offer once to generate one with the **create-verification-skill** skill. If the user says no, move on without pushing.

### 7. Offer a formal verification skill (optional)

Check whether the project already has a skill that runs a model checker, a proof, or another verifier against the code. If not, offer once to generate one with the **create-formal-verification-skill** skill, so agents can prove a key property holds in every case in scope. If the user says no, move on without pushing.
