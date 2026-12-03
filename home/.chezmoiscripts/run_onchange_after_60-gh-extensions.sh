#!/bin/bash
set -uo pipefail
printf '\n\033[1;34m==> %s\033[0m\n' "gh extensions"
export PATH=/opt/homebrew/bin:$PATH
gh auth status >/dev/null 2>&1 || { echo "gh not logged in, skipping extensions" >&2; exit 0; }
installed=$(gh extension list)
for ext in github/gh-copilot github/gh-stack; do
  grep -q "${ext#*/}" <<< "$installed" || gh extension install "$ext"
done
