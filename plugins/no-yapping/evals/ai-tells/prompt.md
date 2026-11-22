---
max_turns: 4
allowed_tools: [Skill]
---

Write the opening paragraph for the README of `logpipe`. It is a small CLI that tails log files and
uploads them to S3 in batches every minute. It retries failed uploads and keeps a local buffer when
the network is down.
