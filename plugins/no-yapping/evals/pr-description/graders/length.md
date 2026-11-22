---
type: regex
name: five lines plus a test plan
pattern: '^(?:(?!\n+🤖 Generated with)[\s\S]){800,}'
flags: 'u'
match: not_contains
weight: 3
---
