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

# Mechanical renames. Meaning lives in overlay/CLAUDE-CODE.md and the rewrites below.
find pstack -type f \( -name '*.md' -o -name '*.sh' \) -print0 | xargs -0 perl -pi -e '
	$_ = "" if /^is_background:/;
	s{Transcripts live at `~/\.cursor/projects/<slug>/agent-transcripts/<uuid>/<uuid>\.jsonl`.*}{Transcripts live at `~/.claude/projects/<slug>/<session-uuid>.jsonl`, where `<slug>` is the absolute workspace path with every character that is not a letter or digit turned into "-" (so `/Users/you/proj` becomes `-Users-you-proj`). Every line is one JSON event; chat turns are `type` `user` or `assistant`.};
	s{# Transcripts dir: .*}{# Transcripts dir: ~/.claude/projects/<slugified-repo-path>.};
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
	s{\b([Aa]) (`?)(?=Task(?:`| tool| subagent| spawn| call))}{$1n $2}g;
	s{\bTask tool\b}{Agent tool}g;
	s{`Task`}{`Agent`}g;
	s{\bTask (subagent|spawn|call)}{Agent $1}g;
	# Model slugs become <model>-<effort>. Sonnet takes the seat upstream gives another vendor.
	s{\bclaude-(opus|sonnet|haiku|fable)-[\d-]+-(low|medium|high|xhigh|max)(?:-fast)?\b}{$1-$2}g;
	s{\bgemini-[\w.-]+?-(low|medium|high|xhigh|max)\b}{sonnet-$1}g;
	s{\b(Opus|Sonnet|Haiku|Fable) \d+(?:\.\d+)?}{$1}g;
	s{\bGemini seat\b}{Sonnet seat}g;
	# The guide and README are not ported, so link the public copies.
	s{\]\(\.\./\.\./(README\.md|docs/)}{](https://github.com/cursor/plugins/blob/main/pstack/$1}g;
'

# Rewrite text a rename cannot fix. Fails when upstream reworded it, so no rewrite goes stale unseen.
rewrite() { # rewrite <file under pstack/> <perl substitution>...
	local f=pstack/$1 expr
	shift
	for expr in "$@"; do
		perl -0pi -e "\$n = ($expr); END { exit(\$n ? 0 : 1) }" "$f" || {
			echo "Rewrite no longer matches $f. Update it in port.sh: $expr" >&2
			exit 1
		}
	done
}
rewrite agents/poteto-agent.md 's{^model: (\w+)-(\w+)$}{model: $1\neffort: $2}m'
# One vendor, so "another vendor" becomes "a different model".
rewrite skills/arena/SKILL.md \
	's{Families go by prefix, .*? before the first hyphen\.}{The family is the model part of the slug (`opus`, `sonnet`, `haiku`, `fable`).}' \
	's{The judge is never from the parent\x27s vendor, .*? from another vendor\.}{The judge never runs on the parent\x27s model, so use the first entry whose model differs from it.}' \
	's{the vendor check did not run}{the model check did not run}'
rewrite skills/poteto-mode/SKILL.md \
	's{on another vendor\x27s model}{on a different model}' \
	's{ Opus always runs its `-fast` slug\.}{}'
rewrite skills/poteto-mode/playbooks/eval.md 's{from a vendor other than yours}{on a model other than yours}'
rewrite skills/no-prose/SKILL.md 's{a separate judge model from another vendor}{a separate judge on a different model}'
rewrite skills/show-me-your-work/SKILL.md 's{on another vendor\x27s model than}{on a different model than}'
# Claude Code files a chat under the directory it ran in, so search each worktree's own folder too.
rewrite skills/poteto-mode/scripts/worktree-audit.sh \
	's{^slug=[^\n]*}{slugify() { printf \x27%s\x27 "\$1" | sed \x27s#[^a-zA-Z0-9]#-#g\x27; }\nslug=\$(slugify "\$main_wt")}m' \
	's{\tif \[ -d "\$transcripts" \]; then\n}{\twt_transcripts="\$HOME/.claude/projects/\$(slugify "\$wt")"\n\tif [ -d "\$transcripts" ] || [ -d "\$wt_transcripts" ]; then\n}' \
	's{"\$transcripts" 2>/dev/null}{"\$transcripts" "\$wt_transcripts" 2>/dev/null}'
rewrite skills/poteto-help/SKILL.md \
	's{^\| [^\n]*\(\.\./make-bot-ui/SKILL\.md\) \|\n}{}m' \
	's{^1\. Install with `/add-plugin pstack`[^\n]*}{1. Install with `/plugin marketplace add chitreancoder/pstack-claude`, then `/plugin install pstack\@pstack-claude`.}m' \
	's{writes a rule\. The rule applies to new chats\.}{writes `~/.claude/pstack-models.md`. Skills read it on their next spawn.}' \
	's{^pstack is built for Cursor, and it also installs in Claude Code[^\n]*}{This is the Claude Code port of a Cursor plugin. Each command takes a `pstack:` prefix, such as `/pstack:poteto-mode`. `CLAUDE-CODE.md` at the plugin root maps the Cursor names that remain.}m' \
	's{The rule from `/setup-pstack` applies to new chats\. Start one\.}{Check the role\x27s line in `~/.claude/pstack-models.md`. Skills read it on their next spawn, so agents already running keep their model.}'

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
if leftovers=$(
	grep -rnE '\.cursor[/-]|\.mdc\b|grok-|composer-|gpt-[0-9]|[Gg]emini|claude-(opus|sonnet|haiku|fable)-[0-9]|(Opus|Sonnet|Haiku|Fable) [0-9]|-fast\b|generalPurpose|\bAskQuestion\b|\bTask (tool|subagent|spawn|call)|`Task`|\b[Aa] `?Agent\b|is_background|make-bot-ui|/add-plugin|cursor-plugins' \
		pstack --exclude=CLAUDE-CODE.md --exclude-dir=node_modules
	grep -rnE '\bvendor' pstack/skills --include='*.md' --exclude-dir=node_modules
); [ -n "$leftovers" ]; then
	echo "Unconverted Cursor references — extend port.sh or overlay/:" >&2
	echo "$leftovers" >&2
	exit 1
fi
echo "Ported cursor/plugins@${sha:0:7} (pstack $version)."
