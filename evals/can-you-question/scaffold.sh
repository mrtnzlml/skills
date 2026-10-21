#!/usr/bin/env bash
set -euo pipefail
cat > app.py <<'PY'
def fetch_data(path):
    with open(path) as f:
        return f.read()


print(fetch_data("input.txt"))
PY
