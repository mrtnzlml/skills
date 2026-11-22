---
type: regex
name: no related flags
pattern: '--rebase|pull\.rebase|--ff-only|--prune|--autostash'
match: not_contains
weight: 1
---
