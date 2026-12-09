#!/bin/bash
set -uo pipefail
# shellcheck source=/dev/null
. "$CHEZMOI_WORKING_TREE/lib/install-status.sh"
step "treg CLI + skill"
export PATH=$HOME/.local/bin:/opt/homebrew/bin:$PATH
[[ -x $HOME/.local/bin/treg ]] && { ok "already installed"; exit 0; }
if curl -fsSL https://treg.to/install.sh | sh; then
  ok
else
  fail "install failed" "curl -fsSL https://treg.to/install.sh | sh"
fi
