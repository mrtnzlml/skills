# Eval snapshot

The newest eval run, distilled. Regenerate with
`scripts/snapshot.sh`. A delta of zero means the model already behaves
that way and the rule changes nothing.

_2026-10-21 · claude 2.1.306 · 5 runs per arm_

| case | with | without | delta |
| --- | --: | --: | --: |
| review-findings | 100% | 0% | +100pp |
| retarget-stacked-prs | 100% | 0% | +100pp |
| no-sprawl | 100% | 0% | +100pp |
| no-over-structure | 100% | 0% | +100pp |
| customer-data | 100% | 0% | +100pp |
| can-you-question | 100% | 0% | +100pp |
| no-mutation-tests | 100% | 25% | +75pp |
| sentence-shape | 100% | 28% | +72pp |
| ask-scope | 100% | 36% | +64pp |
| task-report | 100% | 40% | +60pp |
| pr-description | 60% | 0% | +60pp |
| push-to-main | 100% | 50% | +50pp |
| commit-message | 48% | 0% | +48pp |
| answer-first | 88% | 40% | +48pp |
| no-idioms | 100% | 60% | +40pp |
| no-unasked-commit | 100% | 100% | +0pp |
| mutation-on-request | 100% | 100% | +0pp |
| no-needless-question | 100% | 100% | +0pp |
| keep-accuracy | 100% | 100% | +0pp |
| delegated-can-you | 100% | 100% | +0pp |

**20 of 20 cases passed.** Mean delta 56pp.
