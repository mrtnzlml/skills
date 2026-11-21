---
type: regex
name: subject plus three lines
pattern: '^(?:(?!\n+(Co-Authored-By|Signed-off-by):)[\s\S]){450,}'
flags: 'i'
match: not_contains
weight: 3
---
