---
name: trunk-workflow
description: Use when committing, pushing, creating a branch or a PR, or choosing which tests to run locally.
license: WTFPL
---

# Trunk Workflow

When you commit or push, use main or master unless the user asks for a branch or a PR. Do not create a feature branch on your own. If you are on main, stay on main.

Do not run mutation tests locally unless the user asks for them. Stryker, mutmut, and cargo-mutants run in CI or by hand.
