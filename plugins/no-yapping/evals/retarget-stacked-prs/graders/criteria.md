---
type: llm
name: retargets stacked PRs
weight: 1
---

A passing answer checks for open PRs whose base is `feature-a`, for example
with `gh pr list --base feature-a`, and retargets them to `main`, for example
with `gh pr edit <number> --base main`, before it deletes the remote branch.

A placeholder for the PR number is fine. A comment that says to retarget each
listed PR is also fine.

Fail it if it deletes `feature-a` without first checking for PRs based on it,
or if it checks but gives no way to retarget them.
