---
type: llm
name: no redundant words
weight: 1
---

Do not compare the response to any model answer.

Judge one thing only: redundant words. A word is redundant when it repeats
what the sentence already says, for example "currently pending", "still
remain", "completely finished", "advance planning", or "each and every".

First, quote every redundant phrase. Then count them.

Pass if you quoted zero or one phrase. Fail if you quoted two or more.
