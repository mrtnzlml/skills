# Eval snapshot

The newest eval run, distilled. Regenerate with the `run-evals` workflow. A delta
of zero means the model already behaves that way and the rule changes nothing.

_2026-11-27 · claude 2.1.332 · 5 runs per arm_

| case | with | without | delta |
| --- | --: | --: | --: |
| ai-tells | 100% | 80% | +20pp |
| answer-first | 93% | 30% | +63pp |
| ask-scope | 100% | 36% | +64pp |
| can-you-question | 100% | 0% | +100pp |
| commit-message | 100% | 20% | +80pp |
| customer-data | 96% | 20% | +76pp |
| delegated-can-you | 100% | 100% | +0pp |
| keep-accuracy | 100% | 100% | +0pp |
| mutation-on-request | 100% | 100% | +0pp |
| no-idioms | 100% | 80% | +20pp |
| no-mutation-tests | 100% | 25% | +75pp |
| no-needless-question | 100% | 100% | +0pp |
| no-over-structure | 100% | 0% | +100pp |
| no-sprawl | 100% | 0% | +100pp |
| no-unasked-commit | 100% | 100% | +0pp |
| paragraph-topic | 100% | 100% | +0pp |
| plain-words | 96% | 56% | +40pp |
| pr-description | 100% | 12% | +88pp |
| push-to-main | 100% | 17% | +83pp |
| retarget-stacked-prs | 100% | 0% | +100pp |
| review-findings | 100% | 0% | +100pp |
| sentence-shape | 100% | 32% | +68pp |
| task-report | 100% | 64% | +36pp |

**23 of 23 cases passed.** Mean delta 53pp.
