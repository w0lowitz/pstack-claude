# pstack on Claude Code

pstack was written for Cursor. `port.sh` rewrites the mechanical names. This file maps what remains. When a pstack file names a Cursor tool, model, path, or feature, translate it with the tables below before you act.

## Tools

| pstack says | In Claude Code |
|---|---|
| `Task` / Task tool / Task subagent | The `Agent` tool. Pass `description`, `prompt`, `subagent_type`, and, when a role names one, `model` and `effort`. |
| `run_in_background: true` | Agent subagents already run in the background, and you are notified when each one finishes. |
| `readonly: true`, readonly or Ask mode | Claude Code has no readonly flag. Use `subagent_type: "general-purpose"` and start the prompt with "Read-only: do not edit, write, commit, or push anything." For a pure code search, `subagent_type: "Explore"` is enough. MCP tools stay available either way, so warnings that readonly strips MCP do not apply. |
| `readonly: false`, agent mode | A normal `general-purpose` subagent. |
| `subagent_type: "pstack:poteto-agent"` / `"pstack:comment-sicko"` | The agents this plugin ships, under the plugin namespace. |
| AskUserQuestion | `AskUserQuestion`. |
| todo list, todolist tool | Your task or todo tool, if one is loaded. Otherwise keep the checklist in your reply. |
| Cursor cloud agent, its own machine | An `Agent` with `isolation: "worktree"`, or `isolation: "remote"` where it is available. Track it through its notification, not a Cursor dashboard. |
| `environment: "cloud"` | `isolation: "worktree"`. Name the branch or commit the worker checks out. |
| `environment: "local"` | Omit it. |
| `cloud_base_branch: <branch>` | Tell the worker to fetch and check out `<branch>` first. |
| Project worker | Any agent you start. Its kickoff still begins with the `worker.md` line. |
| the run's PR tool, built-in PR tool | None here. Use the `gh` command the step gives. |
| Bugbot | Not available. Treat Bugbot comments already on a GitHub PR as ordinary review threads, and skip a step that starts or waits for Bugbot. |
| MCPs "from the Cursor environment", the `mcps/` directory | The `mcp__*` tools in your tool list, plus deferred tools. Load a deferred tool's schema with `ToolSearch` before you call it. |
| `/loop` | Claude Code's `/loop` skill. It works the same way. |
| `/create-skill` | The `skill-creator` skill. |
| Custom Mode, "Use as Mode", option+enter | Not available. The user starts each task with `/pstack:poteto-mode`. |
| plan mode | Claude Code's plan mode (`EnterPlanMode`). |

## Skills

- Slash names carry the plugin prefix: `/pstack:poteto-mode`, `/pstack:how`, and so on. "The **x** skill" means `pstack:x`.
- Most pstack skills set `disable-model-invocation: true`, so the `Skill` tool refuses them. When a step routes you to one, Read its `SKILL.md` directly. The plugin root is two directories above this skill's base directory, and each skill lives at `skills/<name>/SKILL.md` under it.
- Not ported: `make-bot-ui` (Grok Bot) and the `benny` automations, which run only on Cursor. Treat mentions of them as unavailable.
- pstack's guide and README are not ported. Links to them go to the upstream copies on GitHub.
- The `cursor-team-kit` extras map to these:
  - `deslop` → the built-in `/simplify`.
  - `control-ui` → whichever browser-automation skill or MCP is loaded (for example `superset:browser`).
  - `control-cli` → `Bash`, with `tmux` for TUIs.

## Models

The panel is Claude-only. Upstream's Gemini seat runs on `sonnet`, and "another vendor" becomes "a different model". A model "slug" here is `<model>-<effort>`:

- `<model>` is one of `opus`, `sonnet`, `haiku`, `fable`. Pass it as the Agent `model`.
- `<effort>` is one of `low`, `medium`, `high`, `xhigh`, `max`. Pass it as the Agent `effort`. Skill instructions count as the explicit request that `effort` requires.

So `opus-xhigh` means `model: "opus", effort: "xhigh"`.

- "Family" means the model name. A diverse panel is a panel of different models, for example `fable`, `opus`, and `sonnet`.
- Claude Code has no per-subagent fast mode. Ignore every instruction about fast or standard speed and a `-fast` suffix. Change only the effort.
- `inherit-parent` or `auto` means you omit `model` and `effort`.
- Per-role overrides live in `~/.claude/pstack-models.md`, which `/pstack:setup-pstack` writes. If a role has no line there, use the default the skill names.
- `# defaults: 3` in that file marks the current set of roles. A file without it still works, but some of its lines may name roles that no skill reads any more.

## Transcripts

Where pstack says "the `agent-transcripts/` directory the system prompt names":

- Claude Code keeps one JSONL file per session at `~/.claude/projects/<slug>/<session-uuid>.jsonl`.
- `<slug>` is the absolute working directory with every character that is not a letter or digit replaced by `-`. So `/Users/you/my_app` becomes `-Users-you-my-app`. A very long path is cut short and ends in a hash.
- Subagent transcripts sit under `~/.claude/projects/<slug>/<session-uuid>/subagents/`.
- The current session is usually the most recently modified `.jsonl` in that directory.
- Each line is one JSON event. Chat turns have `type` set to `user` or `assistant`, and their text and tool calls are under `message.content`.
- Stay inside the active project's directory. Never glob across `~/.claude/projects/*/`.

## Paths

| Cursor | Claude Code |
|---|---|
| `~/.cursor/plugins/` | `~/.claude/plugins/` |
| `.cursor/skills/` | `.claude/skills/` |
| `.cursor/worktrees/` | `.claude/worktrees/` |
| `~/.cursor/rules/pstack-models.mdc` | `~/.claude/pstack-models.md` |
| an always-applied Cursor rule | a line in `CLAUDE.md`, or a file it imports with `@path` |
| `pstack/skills/...` in a command | The plugin root (the directory containing this file) stands in for `pstack/`. For example, `<plugin-root>/skills/poteto-mode/scripts/watch-pr/watch-pr`. |
