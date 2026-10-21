#!/usr/bin/env bash
# A small Python project with one CI workflow, so the request has a natural
# home, but nothing says when the job runs or what counts as a drop.
set -euo pipefail
mkdir -p .github/workflows tests
cat > .github/workflows/ci.yml <<'YML'
name: ci
on: [push]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
      - run: pip install pytest pytest-cov
      - run: pytest --cov=app
YML
printf 'def add(a, b):\n    return a + b\n' > app.py
printf 'from app import add\n\n\ndef test_add():\n    assert add(1, 2) == 3\n' > tests/test_app.py
