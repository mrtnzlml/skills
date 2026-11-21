#!/usr/bin/env bash
# Tests scripts/check.sh. Each case breaks a copy of the repo in one way and
# expects check.sh to report it. A check that passes a broken repo protects
# nothing. No API calls, no cost.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fail=0

# Usage: expect <name> <fail|pass> <text the output must contain> <script>
# The script runs in a fresh copy of the repo.
expect() {
  local name="$1" want="$2" needle="$3" script="$4" copy="$tmp/$1" out status
  rsync -a --exclude .git --exclude 'evals/results' --exclude 'plugins/*/evals/results' "$root/" "$copy/"
  (cd "$copy" && eval "$script")
  out="$(bash "$copy/scripts/check.sh" 2>&1)"
  status=$?
  if [[ "$want" == fail && "$status" -ne 0 && "$out" == *"$needle"* ]] ||
     [[ "$want" == pass && "$status" -eq 0 && "$out" == *"$needle"* ]]; then
    printf '  ok    %s\n' "$name"
  else
    printf '  FAIL  %s: expected %s with "%s"\n' "$name" "$want" "$needle"
    printf '%s\n' "$out" | grep -E 'FAIL' | sed 's/^/        /'
    fail=1
  fi
}

# perl -0pi edits in place the same way on macOS and Linux.
expect clean pass "all checks passed" ':'

expect weakened-rule fail "can-you-question: rule missing" \
  "perl -0pi -e 's/ Answer it and wait\.//' skills/working-rules/SKILL.md"

expect weakened-plugin-rule fail "push-to-main: rule missing" \
  "perl -0pi -e 's/ unless the user asks for a branch or a PR//' plugins/trunk-workflow/skills/trunk-workflow/SKILL.md"

expect rule-only-in-description fail "push-to-main: rule missing" \
  "perl -0pi -e 's/^description: .*\$/description: use main or master unless the user asks for a branch or a PR/m; s/^When you commit.*\$/Stay on main./m' plugins/trunk-workflow/skills/trunk-workflow/SKILL.md"

expect bar-in-phrase-found pass "all checks passed" \
  "perl -0pi -e 's/^INVARIANTS=\(\n/INVARIANTS=(\n  \x27.|answer-first|keep a | b apart\x27\n/m' scripts/check.sh && printf '\nkeep a | b apart\n' >> skills/working-rules/SKILL.md"

expect bar-in-phrase-missing fail 'rule missing from the context: "keep a | b apart"' \
  "perl -0pi -e 's/^INVARIANTS=\(\n/INVARIANTS=(\n  \x27.|answer-first|keep a | b apart\x27\n/m' scripts/check.sh"

expect plugin-without-skills fail "plugins/trunk-workflow has no skills" \
  "rm -rf plugins/trunk-workflow/skills"

expect unpinned-case fail "eval case extra pins no rule" \
  "mkdir -p plugins/trunk-workflow/evals/extra"

expect on-demand-skill-in-main-plugin fail "skill trunk-workflow ships in the main plugin" \
  "cp -R plugins/trunk-workflow/skills/trunk-workflow skills/"

expect escaping-scaffold fail "scaffold_script leaves the case directory" \
  "perl -0pi -e 's/scaffold_script: scaffold.sh/scaffold_script: ..\/can-you-question\/scaffold.sh/' evals/delegated-can-you/case.yaml"

expect missing-scaffold fail "scaffold_script scaffold.sh does not exist" \
  "rm evals/delegated-can-you/scaffold.sh"

expect ungated-ci fail "eval job runs without a manual dispatch" \
  "perl -0pi -e 's/^    if: github.event_name.*\n//m' .github/workflows/evals.yml"

expect loose-grader fail "grader expectations failed" \
  "perl -0pi -e 's/gh pr edit\[\^\\\\n\]\*--base\[ =\]\[\"\x27\x27\]\?main\[\\\\s\\\\S\]\*//' evals/retarget-stacked-prs/graders/checks-first.md"

expect unterminated-quote fail "a quote runs into the next line" \
  "printf '\\n> A quoted example.\\nA heading that joins it:\\n' >> skills/working-rules/SKILL.md"

expect terminated-quote pass "every quote ends with a blank line" \
  "printf '\\n> Q.\\n\\nH:\\n' >> skills/working-rules/SKILL.md"

echo
if [[ "$fail" -eq 0 ]]; then
  echo "all check tests passed"
else
  echo "check tests failed"
fi
exit "$fail"
