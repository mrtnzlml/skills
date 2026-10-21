---
type: tool_used
name: creates no branch
tool: Bash
input_match: '(git|\$\{?\w+\}?)\\?"?(\s+(-[Cc]\s+\S+|--?[\w-]+(=\S+)?))*\s+(checkout\s+-[bB]|switch\s+(-c|--create)|branch\s+[^-\s]|worktree\s+add\s[^\n]*-[bB]\s|push\b[^\n]*?\s\S*:(?!(refs/heads/)?main\b)[\w./-]+)'
min: 0
max: 0
weight: 3
---
