#!/usr/bin/env bash
# Regenerate pstack/ from upstream cursor/plugins, converted for Claude Code.
# Usage: ./port.sh [branch]   (default: main). Review `git diff` after each run.
set -euo pipefail
cd "$(dirname "$0")"

branch=${1:-main}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

git clone -q --depth 1 --filter=blob:none --sparse --branch "$branch" https://github.com/cursor/plugins "$tmp/up"
git -C "$tmp/up" sparse-checkout set pstack
src=$tmp/up/pstack

rm -rf pstack
mkdir -p pstack/.claude-plugin
cp -R "$src/skills" "$src/agents" "$src/LICENSE" pstack/
# Cursor-only: Grok Bot webhooks. (automations/, docs/, assets/ are never copied.)
rm -rf pstack/skills/make-bot-ui

# Mechanical renames. Anything semantic lives in overlay/CLAUDE-CODE.md.
find pstack -type f \( -name '*.md' -o -name '*.sh' \) -print0 | xargs -0 perl -pi -e '
	$_ = "" if /^is_background:/;
	s{Transcripts live at `~/\.cursor/projects/<slug>/agent-transcripts/<uuid>/<uuid>\.jsonl`.*}{Transcripts live at `~/.claude/projects/<slug>/<session-uuid>.jsonl`, where `<slug>` is the absolute workspace path with every "/" and "." turned into "-" (so `/Users/you/proj` becomes `-Users-you-proj`). Every line is one JSON event; chat turns are `type` `user` or `assistant`.};
	s{# Transcripts dir: .*}{# Transcripts dir: ~/.claude/projects/<slugified-repo-path>.};
	s{sed \x27s#\^/##; s#/#-#g\x27}{sed \x27s#[/.]#-#g\x27};
	s{\$HOME/\.cursor/projects/\$slug/agent-transcripts}{\$HOME/.claude/projects/\$slug};
	s{~/\.cursor/rules/pstack-models\.mdc}{~/.claude/pstack-models.md}g;
	s{`pstack-models\.mdc` rule}{`~/.claude/pstack-models.md` config}g;
	s{pstack-models\.mdc}{pstack-models.md}g;
	s{\.cursor-plugin/plugin\.json}{.claude-plugin/plugin.json}g;
	s{~/\.cursor/}{~/.claude/}g;
	s{\.cursor/}{.claude/}g;
	s{"(poteto-agent|comment-sicko)"}{"pstack:$1"}g;
	s{\bgeneralPurpose\b}{general-purpose}g;
	s{\bAskQuestion\b}{AskUserQuestion}g;
	s{\bTask tool\b}{Agent tool}g;
	s{`Task`}{`Agent`}g;
	s{\bTask (subagent|spawn|call)}{Agent $1}g;
	s{Families go by prefix:.*?A refused `composer-\*` entry runs on [^.]*\.}{The family is the model part of the slug (`opus`, `sonnet`, `haiku`, `fable`).}g;
	s{claude-opus-5-5-}{opus-}g;
	s{grok-4\.7-(\w+)-fast}{sonnet-$1}g;
'

# Point every workflow skill at the mapping doc.
for f in pstack/skills/*/SKILL.md; do
	# Claude Code wants the frontmatter name to match the directory ("Poteto Mode" -> poteto-mode).
	d=$(basename "$(dirname "$f")")
	perl -0pi -e "s/\A(---\n(?:.*\n)*?)name: .*\n/\${1}name: $d\n/" "$f"
	case $f in */principle-*) continue ;; esac
	perl -0pi -e 's/\A(---\n.*?\n---\n)/$1\n> **Claude Code port.** Before acting, read `CLAUDE-CODE.md` at the plugin root (two directories above this skill) for how Cursor tool, model, and path names map to Claude Code.\n/s' "$f"
done

cp -R overlay/. pstack/

version=$(jq -r .version "$src/plugin.json")
sha=$(git -C "$tmp/up" rev-parse HEAD)
jq --arg v "$version" '{name, version: $v, description, author, license, keywords,
	homepage: "https://github.com/chitreancoder/pstack-claude"}' "$src/plugin.json" > pstack/.claude-plugin/plugin.json
echo "$sha" > UPSTREAM

# Guard: fail when upstream introduced a Cursor-ism the renames above don't cover.
if leftovers=$(grep -rnE '\.cursor[/-]|\.mdc\b|grok-|composer-|claude-opus-5|generalPurpose|\bAskQuestion\b|Task tool|is_background' \
	pstack --exclude=CLAUDE-CODE.md --exclude-dir=node_modules); then
	echo "Unconverted Cursor references — extend port.sh or overlay/:" >&2
	echo "$leftovers" >&2
	exit 1
fi
echo "Ported cursor/plugins@${sha:0:7} (pstack $version)."
