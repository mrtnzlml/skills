#!/usr/bin/env bash
# Injects the full text of every skill in skills/ into every session. A skill on
# its own is loaded on demand and cannot reliably shape every reply.
#
# Runs on two events. SessionStart context reaches the main thread only, so
# SubagentStart repeats the injection for every Task-spawned agent. Both take
# the same additionalContext payload; only the event name differs.
#
# Every skill in skills/ costs its full length in tokens in EVERY session. A
# skill that must not apply to all work belongs in its own plugin.
#
# Usage: inject-skills.sh [SessionStart|SubagentStart]

set -euo pipefail

event="${1:-SessionStart}"
root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

if ! command -v jq >/dev/null 2>&1; then
  echo "inject-skills.sh: jq not found, injecting nothing" >&2
  exit 1
fi

context="The skills below are already loaded. Follow them. Do not invoke them again."

# The name and description only matter for discovery. A plain sed range would
# swallow a whole file that has no frontmatter, so match the opening --- first.
for file in "$root"/skills/*/SKILL.md; do
  [[ -f "$file" ]] || continue
  context+=$'\n\n'"$(awk 'NR == 1 && $0 == "---" { fm = 1; next }
                         fm && $0 == "---"      { fm = 0; next }
                         !fm' "$file")"
done

jq -n --arg event "$event" --arg ctx "$context" \
  '{hookSpecificOutput: {hookEventName: $event, additionalContext: $ctx}}'
