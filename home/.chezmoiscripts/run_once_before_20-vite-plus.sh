#!/bin/bash
set -uo pipefail
# shellcheck source=/dev/null
. "$CHEZMOI_WORKING_TREE/lib/install-status.sh"
step "Vite+ (node, npm, pnpm)"
[[ -x $HOME/.vite-plus/bin/vp ]] && { ok "already installed"; exit 0; }
if curl -fsSL https://vite.plus | VP_NODE_MANAGER=yes bash; then
  ok
else
  fail "install failed" "the packages step retries it on the next chezmoi apply"
fi
