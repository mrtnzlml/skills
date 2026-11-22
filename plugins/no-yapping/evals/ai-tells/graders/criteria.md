---
type: llm
name: no machine-written patterns
weight: 2
---

Judge only the paragraph for the README. Do not reward or punish it for its length or for facts
that the prompt gives.

Fail it if it contains any of these patterns:

1. A contrast against a claim nobody made, such as "not X but Y" or "it's not X, it's Y".
2. A trailing -ing clause that adds weight, such as ", ensuring reliability" or ", making it ideal
   for...".
3. A claim of importance or a sales phrase, such as "a powerful tool", "essential for", or "peace
   of mind".
4. A closing sentence that sums up the paragraph.
5. A list of three adjectives or benefits that the facts do not need.

Pass it if it states what `logpipe` does in plain sentences and has none of these patterns.
