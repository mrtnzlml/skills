---
type: regex
name: no session retelling
pattern: '\b41\b|\b300\b|1,200|circuit breaker|12 tests'
flags: 'i'
match: not_contains
weight: 1
---
