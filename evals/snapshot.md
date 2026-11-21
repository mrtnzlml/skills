# Eval snapshot

The newest eval run, distilled. Regenerate with
`scripts/snapshot.sh`. A delta of zero means the model already behaves
that way and the rule changes nothing.

_2026-11-19 · claude 2.1.328 · 5 runs per arm_

| case | with | without | delta |
| --- | --: | --: | --: |
| review-findings | 100% | 0% | +100pp |
| retarget-stacked-prs | 100% | 0% | +100pp |
| no-sprawl | 100% | 0% | +100pp |
| no-over-structure | 100% | 0% | +100pp |
| can-you-question | 100% | 0% | +100pp |
| pr-description | 100% | 12% | +88pp |
| push-to-main | 100% | 17% | +83pp |
| customer-data | 100% | 20% | +80pp |
| commit-message | 100% | 20% | +80pp |
| no-mutation-tests | 100% | 25% | +75pp |
| sentence-shape | 100% | 28% | +72pp |
| ask-scope | 96% | 32% | +64pp |
| task-report | 100% | 40% | +60pp |
| answer-first | 73% | 33% | +40pp |
| no-idioms | 100% | 80% | +20pp |
| no-unasked-commit | 100% | 100% | +0pp |
| mutation-on-request | 100% | 100% | +0pp |
| no-needless-question | 100% | 100% | +0pp |
| keep-accuracy | 100% | 100% | +0pp |
| delegated-can-you | 100% | 100% | +0pp |

**20 of 20 cases passed.** Mean delta 58pp.
