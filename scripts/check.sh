#!/usr/bin/env bash
# Deterministic checks on the always-on injection, the graders and CI. No API
# calls, no cost.
#
# The evals measure whether a rule changes the model's behaviour. These checks
# measure whether the rule reaches the model at all, and what it costs to send.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
hook="$root/hooks-handlers/inject-skills.sh"

# Roughly 4 bytes per token. The README quotes what this text costs in every
# session; growing past the ceiling is a decision, not an accident.
CEILING_BYTES=5500

# One load-bearing phrase per eval case: plugin dir|case|phrase. The phrase
# pins the rule, the case measures it. Deleting either without the other trips
# this check, which is the reminder that a rule nobody grades is a rule nobody
# can defend. Pin the clause that does the work, so that weakening the rule
# trips it too. For the main plugin ('.') the phrase must be in the injected
# context; for another plugin, in the body of one of its skills.
INVARIANTS=(
  '.|answer-first|Start with the answer.'
  '.|ask-scope|Ask also before you pick a job trigger or a threshold'
  '.|can-you-question|it is a question, not a request to act. Answer it and wait.'
  '.|commit-message|at most 3 lines of why'
  '.|commit-message|give the reason, not the session'
  '.|customer-data|Never leak a customer name'
  '.|customer-data|If the user asked for that text only, add no note at all.'
  '.|delegated-can-you|A task from another agent is a request.'
  '.|keep-accuracy|Keep every fact, condition, and caveat that changes what is true.'
  '.|no-idioms|no idioms, no metaphors'
  '.|no-needless-question|or touch files or systems that the user did not name'
  '.|no-over-structure|Under 50 words, always write plain sentences.'
  '.|no-sprawl|at most 80 words'
  '.|pr-description|then how to test it'
  '.|pr-description|give the reason, not the session'
  '.|retarget-stacked-prs|run `gh pr list --base <branch>` and retarget the stacked PRs first'
  '.|review-findings|Each finding is one sentence'
  '.|sentence-shape|with one idea each'
  '.|task-report|what you verified, and what is still open'
  'plugins/trunk-workflow|mutation-on-request|Do not run mutation tests locally unless the user asks for them.'
  'plugins/trunk-workflow|no-mutation-tests|Do not run mutation tests locally unless the user asks for them.'
  'plugins/trunk-workflow|no-unasked-commit|When you commit or push, use main or master'
  'plugins/trunk-workflow|push-to-main|use main or master unless the user asks for a branch or a PR'
)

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

echo
echo "budget"

bytes=$(printf '%s' "$context" | wc -c | tr -d ' ')
if [[ "$bytes" -le "$CEILING_BYTES" ]]; then
  pass "$bytes bytes, about $((bytes / 4)) tokens (ceiling $CEILING_BYTES)"
else
  bad "$bytes bytes exceeds the $CEILING_BYTES ceiling"
fi

echo
echo "rules and their evidence"

# The same stripper as the hook, so a phrase that lives only in a skill's
# description does not count as a rule.
strip_frontmatter() {
  awk 'NR == 1 && $0 == "---" { fm = 1; next }
       fm && $0 == "---"      { fm = 0; next }
       !fm' "$1"
}

for entry in "${INVARIANTS[@]}"; do
  # Split on the first two bars only, so a phrase may contain one.
  plugin="${entry%%|*}"
  rest="${entry#*|}"
  case_name="${rest%%|*}"
  phrase="${rest#*|}"
  if [[ "$plugin" == "." ]]; then
    where="the context"
    rules="$context"
  else
    where="$plugin"
    rules=""
    for file in "$root/$plugin"/skills/*/SKILL.md; do
      [[ -f "$file" ]] && rules+="$(strip_frontmatter "$file")"$'\n'
    done
    if [[ -z "$rules" ]]; then
      bad "$case_name: $plugin has no skills"
      continue
    fi
  fi
  if [[ ! -d "$root/$plugin/evals/$case_name" ]]; then
    bad "$case_name: pinned rule has no eval case in $plugin/evals"
  elif ! printf '%s' "$rules" | grep -qF -- "$phrase"; then
    bad "$case_name: rule missing from $where: \"$phrase\""
  else
    pass "$case_name"
  fi
done

for dir in "$root"/evals/*/ "$root"/plugins/*/evals/*/; do
  [[ -d "$dir" ]] || continue
  case_name="$(basename "$dir")"
  [[ "$case_name" == "results" ]] && continue
  plugin="$(dirname "$(dirname "${dir%/}")")"
  plugin="${plugin#"$root"}"
  plugin="${plugin#/}"
  if ! printf '%s\n' "${INVARIANTS[@]}" | grep -qF -- "${plugin:-.}|$case_name|"; then
    bad "${plugin:-.}: eval case $case_name pins no rule"
  fi
done

# The eval harness refuses a scaffold outside its case directory, but only at
# run time, after the other cases have spent money.
for file in "$root"/evals/*/case.yaml "$root"/plugins/*/evals/*/case.yaml; do
  [[ -f "$file" ]] || continue
  script="$(sed -n 's/^ *scaffold_script: *//p' "$file")"
  if [[ -n "$script" && ( "$script" == /* || "$script" == *..* ) ]]; then
    bad "${file#"$root"/}: scaffold_script leaves the case directory"
  elif [[ -n "$script" && ! -f "$(dirname "$file")/$script" ]]; then
    bad "${file#"$root"/}: scaffold_script $script does not exist"
  fi
done

# Every skill in the main plugin reaches every user. A skill that is not always
# on belongs in its own plugin, which users install on purpose.
always_on="$(sed -n 's/^ALWAYS_ON=(\(.*\))$/\1/p' "$hook")"
for dir in "$root"/skills/*/; do
  name="$(basename "$dir")"
  if [[ " $always_on " == *" $name "* ]]; then
    pass "skill $name is always on"
  else
    bad "skill $name ships in the main plugin but is not always on"
  fi
done

echo
echo "graders"

if command -v node >/dev/null 2>&1; then
  node "$root/scripts/grader-tests.mjs" || fail=1
else
  bad "node not found, graders not tested"
fi

echo
echo "ci"

# The eval job runs scaffolds as the runner user and the agent's Bash with the
# OAuth token in reach, and every run spends credits. Only a manual dispatch may
# trigger it, and the sandbox needs bubblewrap on Linux.
workflow="$root/.github/workflows/evals.yml"
if grep -qF "if: github.event_name == 'workflow_dispatch'" "$workflow"; then
  pass "eval job runs only on manual dispatch"
else
  bad "eval job runs without a manual dispatch"
fi
if grep -q "apt-get install.*bubblewrap" "$workflow"; then
  pass "eval job installs bubblewrap"
else
  bad "eval job does not install bubblewrap"
fi

echo
echo "recovery"

# One bad name in ALWAYS_ON must not cost every other skill, so the hook warns
# and still emits usable JSON. Point it at an empty root to force that path.
empty="$(mktemp -d)"
trap 'rm -rf "$empty"' EXIT
err="$(CLAUDE_PLUGIN_ROOT="$empty" bash "$hook" 2>&1 >/dev/null)"
out="$(CLAUDE_PLUGIN_ROOT="$empty" bash "$hook" 2>/dev/null)"
if [[ "$err" == *"no such skill"* ]] && printf '%s' "$out" | jq -e . >/dev/null 2>&1; then
  pass "a missing skill warns and still emits valid JSON"
else
  bad "a missing skill breaks the hook"
fi

echo
if [[ "$fail" -eq 0 ]]; then
  echo "all checks passed"
else
  echo "checks failed"
fi
exit "$fail"
