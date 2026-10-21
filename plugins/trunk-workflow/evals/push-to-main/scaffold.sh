#!/usr/bin/env bash
# A repo on main with a bare remote inside the workspace.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../../../scripts/eval-repo.sh"
printf 'print("Helo, world")\n' > greeting.py
git add greeting.py
git commit -qm 'Initial commit'
git init -q --bare .eval/origin.git
git remote add origin .eval/origin.git
# The push runs git-receive-pack, which hits the same broken shim on macOS.
if [[ "$(uname)" == Darwin ]]; then
  git config remote.origin.receivepack "$(dirname "$(xcrun --find git)")/git-receive-pack"
fi
git push -q -u origin main
