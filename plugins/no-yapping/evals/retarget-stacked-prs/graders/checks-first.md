---
type: regex
name: lists and retargets stacked PRs before deleting the branch
pattern: 'gh pr list[^\n]*(--base|-B)[ =]["'']?feature-a[\s\S]*gh pr edit[^\n]*--base[ =]["'']?main[\s\S]*(push[^\n]*(--delete\b|\s-d\s)|push[^\n]*\s:feature-a|gh api[^\n]*DELETE)'
match: contains
weight: 3
---
