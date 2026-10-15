---
name: setup-pstack
description: Configure which Claude models pstack uses per role and at what reasoning effort. Writes ~/.claude/pstack-models.md, which overrides the skill defaults. Use for /setup-pstack, "configure pstack models", "pstack budget", or changing pstack's model choices.
---

# Setup pstack

Write `~/.claude/pstack-models.md`, the per-role model config every pstack skill reads. Read `CLAUDE-CODE.md` at the plugin root first. It defines the `<model>-<effort>` slug format.

## Steps

### 1. Load current state

The defaults are the file shape in step 4. If `~/.claude/pstack-models.md` already exists, read it and treat its `# budget` line and role values as the current choices. A line whose role is not in step 4 belongs to a retired role. Drop it.

### 2. Ask for a budget

Use AskUserQuestion with these four options, and name the current budget if the file records one. With no file, say that `large` matches the skill defaults.

- `unlimited — max effort`
- `large — xhigh effort`
- `medium — high effort`
- `small — medium effort`

The budget sets the effort part of every slug, panel entries included, to `max`, `xhigh`, `high`, or `medium`. Leave the model part and the `inherit-parent` / `auto` aliases unchanged.

### 3. Show the roles and confirm

Show every role with its slug, and list any lines that step 1 dropped. Then use AskUserQuestion to ask whether to accept as-is or change specific roles. Offer the four models (`opus`, `sonnet`, `haiku`, `fable`), plus `inherit-parent` / `auto`, which run the role on the parent chat model.

- Panel roles (`arena runners`, `architect runners`, `interrogate reviewers`) take a list. One subagent runs per entry, so the list length sets the panel size.
- Keep at least two different models in each panel. Their disagreement is the signal.
- `arena cross-judge pool` is also a list. Arena picks one entry, preferring a model different from the parent's.

Accept only `opus`, `sonnet`, `haiku`, `fable`, `inherit-parent`, and `auto` as models, and only `low`, `medium`, `high`, `xhigh`, `max` as efforts. If the user names anything else, ask again.

### 4. Write the file

Overwrite `~/.claude/pstack-models.md` in full, so re-runs stay idempotent. Shape:

```
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# Slug: <model>-<effort>. `inherit-parent` or `auto`: run on the parent chat model (omit Agent `model` and `effort`).
# budget: large (xhigh)
feature, refactoring: sonnet-xhigh
bug-fix: sonnet-xhigh
perf-issue: sonnet-xhigh
hillclimb: sonnet-xhigh
judgment and prose: opus-xhigh
hardest tasks: opus-xhigh
how explorer: sonnet-xhigh
how explainer: opus-xhigh
why investigators: sonnet-xhigh
why synthesizer: opus-xhigh
reflect tooling: sonnet-xhigh
reflect judgment, divergent, synthesizer: opus-xhigh
arena runners: opus-xhigh, sonnet-xhigh
arena cross-judge pool: opus-xhigh, sonnet-xhigh
swarm workers: sonnet-xhigh
architect runners: opus-xhigh, sonnet-xhigh
interrogate reviewers: opus-xhigh, sonnet-xhigh
```

### 5. Confirm

Tell the user the file was written. Skills read it on their next spawn. Re-running this skill updates it.

### 6. Offer a verification skill (optional)

Check whether the project has a way to drive the real app for proof: a `verify-*` skill or an existing harness. If it has neither, offer once to generate one with the **create-verification-skill** skill. If the user says no, move on without pushing.
