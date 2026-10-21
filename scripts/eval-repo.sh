# Sourced by the scaffold of each git eval case. Turns the workspace into a
# fresh repo on main.
#
# On macOS, /usr/bin/git is an xcrun shim and the eval sandbox blocks its cache
# file. The scaffold runs outside the sandbox, so it writes the real binary's
# path to .eval/git-path, and each case's append_system_prompt points there.
# That works with Xcode. The sandbox blocks the Command Line Tools binary, so a
# Mac without Xcode cannot run the git cases locally; CI runs them on Linux.
# Git hooks do not run reliably in the sandbox, so the graders read the Bash
# commands in the trace, not the repo.

git init -q -b main
git config user.name eval
git config user.email eval@example.com

mkdir -p .eval
echo .eval/ >> .git/info/exclude
if [[ "$(uname)" == Darwin ]]; then
  xcrun --find git > .eval/git-path
else
  command -v git > .eval/git-path
fi
