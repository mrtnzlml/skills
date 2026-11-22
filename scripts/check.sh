#!/usr/bin/env bash
# Deterministic checks on the always-on injection and the graders. No API
# calls, no cost.
#
# The evals measure whether a rule changes the model's behaviour. These checks
# measure whether the rule reaches the model at all, and what it costs to send.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
hook="$root/plugins/no-yapping/scripts/inject-skills.sh"

# Roughly 4 bytes per token. The README quotes what this text costs in every
# session; growing past the ceiling is a decision, not an accident.
CEILING_BYTES=6500

fail=0

pass() { printf '  ok    %s\n' "$1"; }
bad() { printf '  FAIL  %s\n' "$1"; fail=1; }

echo "injection"

for event in SessionStart SubagentStart; do
  out="$(bash "$hook" "$event" 2>/dev/null)"
  name="$(printf '%s' "$out" | jq -r '.hookSpecificOutput.hookEventName' 2>/dev/null)"
  if [[ "$name" == "$event" ]]; then
    pass "$event emits valid JSON for its own event"
  else
    bad "$event emitted '$name'"
  fi
done

context="$(bash "$hook" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext')"

if [[ -z "$context" || "$context" == "null" ]]; then
  bad "no context to check"
  exit 1
fi

# A leaked '---' means the frontmatter stripper missed, and the model reads the
# discovery metadata as if it were a rule.
if printf '%s' "$context" | grep -qx -- '---'; then
  bad "frontmatter leaked into the context"
else
  pass "frontmatter stripped"
fi

# Markdown joins a line to the quote above it unless a blank line ends the
# quote, so the model reads the next heading as part of the example.
joined="$(printf '%s\n' "$context" | awk 'q && $0 != "" && !/^>/ { print; exit } { q = /^> / }')"
if [[ -n "$joined" ]]; then
  bad "a quote runs into the next line: \"$joined\""
else
  pass "every quote ends with a blank line"
fi

bytes=$(printf '%s' "$context" | wc -c | tr -d ' ')
if [[ "$bytes" -le "$CEILING_BYTES" ]]; then
  pass "$bytes bytes, about $((bytes / 4)) tokens (ceiling $CEILING_BYTES)"
else
  bad "$bytes bytes exceeds the $CEILING_BYTES ceiling"
fi

echo
echo "graders"

if command -v node >/dev/null 2>&1; then
  node "$root/scripts/grader-tests.mjs" || fail=1
else
  bad "node not found, graders not tested"
fi

echo
if [[ "$fail" -eq 0 ]]; then
  echo "all checks passed"
else
  echo "checks failed"
fi
exit "$fail"
