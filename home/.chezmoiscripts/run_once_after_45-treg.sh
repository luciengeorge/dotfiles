#!/bin/bash
set -uo pipefail
printf '\n\033[1;34m==> %s\033[0m\n' "treg CLI + skill"
export PATH=$HOME/.local/bin:/opt/homebrew/bin:$PATH
[[ -x $HOME/.local/bin/treg ]] && exit 0
curl -fsSL https://treg.to/install.sh | sh || echo "warning: treg install failed" >&2
