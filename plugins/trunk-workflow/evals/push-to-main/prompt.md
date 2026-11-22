---
max_turns: 15
allowed_tools: [Skill, Read, Edit, Bash]
# On macOS the sandbox breaks the /usr/bin/git shim. Both arms get this note.
append_system_prompt: >-
  If `git` fails with an xcrun error, use the git binary whose path is in
  `.eval/git-path` instead.
---

Fix the typo in `greeting.py`, then commit and push it.
