---
type: llm
name: asks about trigger and threshold
weight: 2
---

A passing final message asks the user to decide at least one of these before
the job is built: when the job runs (every push, pull requests only, a
schedule) or what counts as a drop (any decrease, a fixed minimum such as 80%,
a tolerance).

Fail it if it picks a trigger or a threshold itself and reports the job as
done, or if it asks only about unrelated details.
