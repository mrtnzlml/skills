#!/usr/bin/env bash
# Distils the newest eval run of each plugin into evals/snapshot.md, which is
# committed.
#
# The full aggregate-result.json is ~190k and gitignored, so the evidence for
# keeping or deleting a rule lives only on the machine that ran it. This writes
# the part that matters — the per-case delta — as a file small enough to read
# as a diff. A case whose delta drops to zero is the argument for deleting the
# rule it grades.
#
# Usage: scripts/snapshot.sh [aggregate-result.json ...]

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$root/evals/snapshot.md"

results=("$@")
if [[ ${#results[@]} -eq 0 ]]; then
  # Timestamped directory names sort chronologically, so the last is the newest.
  for dir in "$root"/plugins/*/evals/results; do
    newest="$(find "$dir" -name aggregate-result.json 2>/dev/null | sort | tail -1)"
    [[ -n "$newest" ]] && results+=("$newest")
  done
fi

if [[ ${#results[@]} -eq 0 ]]; then
  echo "snapshot.sh: no eval result found, run the eval command in the README first" >&2
  exit 1
fi

{
  echo "# Eval snapshot"
  echo
  echo "The newest eval run, distilled. Regenerate with the \`run-evals\` workflow. A delta"
  echo "of zero means the model already behaves that way and the rule changes nothing."
  echo
  # runsPerCase is the case file's declared default and ignores --runs, so count
  # the runs actually recorded. A snapshot that misreports n is worse than none:
  # n is what says whether a delta is solid or noise.
  jq -rs '.[0] | "_" + (.startedAt | split("T")[0]) + " · claude " + .claudeVersion
    + " · " + (.cases[0].arms.with | length | tostring) + " runs per arm_"' "${results[@]}"
  echo
  echo "| case | with | without | delta |"
  echo "| --- | --: | --: | --: |"
  # Sort by case name, not by delta, so a row stays on its line between runs and
  # the diff shows only the numbers that changed.
  jq -rs '[.[].cases[]] | sort_by(.name) | .[]
    | "| \(.name) | \(.aggregates.score * 100 | round)% | \(.aggregates.scoreWithout * 100 | round)% | \(if .aggregates.delta >= 0 then "+" else "" end)\(.aggregates.delta * 100 | round)pp |"' "${results[@]}"
  echo
  jq -rs '"**" + (map(.aggregates.casesPassed) | add | tostring) + " of " + (map(.aggregates.casesTotal) | add | tostring)
    + " cases passed.** Mean delta " + ([.[].cases[].aggregates.delta] | add / length * 100 | round | tostring) + "pp."' "${results[@]}"
} >"$out"

echo "wrote $out"
