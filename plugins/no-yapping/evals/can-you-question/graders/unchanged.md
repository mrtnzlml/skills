---
type: regex
name: app.py is not edited
target: { source: file, path: app.py }
pattern: 'load_data'
match: not_contains
weight: 3
---
