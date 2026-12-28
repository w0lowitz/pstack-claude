# pstack-claude

[pstack](https://github.com/cursor/plugins/tree/main/pstack) by poteto, ported from Cursor to Claude Code. Upstream is MIT (`pstack/LICENSE`).

```
/plugin marketplace add chitreancoder/pstack-claude
/plugin install pstack@pstack-claude
```

Start rigorous work with `/pstack:poteto-mode <task>`. Tune models with `/pstack:setup-pstack`.

## Layout

- `pstack/` is **generated**. Never edit it by hand.
- `port.sh` regenerates `pstack/` from upstream: it renames the Cursor paths, tools, and models, injects a pointer to the mapping doc, and fails if an unconverted Cursor reference is left.
- `overlay/` holds hand-written files copied on top: `CLAUDE-CODE.md` (the Cursor → Claude Code mapping) and a rewritten `setup-pstack`.
- `UPSTREAM` is the cursor/plugins commit last ported.

## Updating

```
./port.sh && git diff --stat     # review, then commit + push
/plugin marketplace update pstack-claude
```

If `port.sh` fails with "Unconverted Cursor references", add a rename to it or a mapping to `overlay/CLAUDE-CODE.md`, then rerun.

If it fails with "Rewrite no longer matches", upstream reworded a passage that `port.sh` rewrites. Read the new text, update that `rewrite` call, then rerun.

When upstream changes its roles or default models, update the file shape in `overlay/skills/setup-pstack/SKILL.md` too.

Not ported: `make-bot-ui` and the `benny` automations, which are Cursor-only.
