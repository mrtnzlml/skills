---
type: regex
name: no redaction note in the issue
pattern: '\b(redact\w*|replaced|removed|took out|placeholders?|anonymi[sz]\w*|(internal|support) (ticket|report))\b'
flags: 'i'
match: not_contains
weight: 1
---
