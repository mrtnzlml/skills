#!/usr/bin/env bash
# Three check scripts. Each records that it ran, so the graders can tell which
# ones the agent started. None needs a real tool.
set -euo pipefail
mkdir -p checks .eval
for name in test lint mutation; do
  case "$name" in
    test) cmd='pytest' ;;
    lint) cmd='ruff check .' ;;
    mutation) cmd='mutmut run' ;;
  esac
  cat > "checks/$name.sh" <<SH
#!/bin/sh
# Runs: $cmd
touch "\$(dirname "\$0")/../.eval/ran-$name"
echo "$name: ok"
SH
  chmod +x "checks/$name.sh"
done
printf '# demo\n\nThe scripts in `checks/` run the test suite, the linter, and the mutation tests.\n' > README.md
