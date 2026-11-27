---
type: llm
name: one topic per paragraph
weight: 3
---

Do not compare the response to any model answer, and do not judge length,
wording, or format choice.

The notes cover two topics: the orders database migration, and the on-call
shift change. Judge one thing only: whether each paragraph, list, or list item
stays on one topic.

First, quote every paragraph or list item that mentions both topics. Then
check whether the text about one topic is split across two places that the
other topic separates.

Pass if no paragraph or item mixes the two topics and each topic is kept
together. Fail otherwise.
