#!/bin/bash
set -uo pipefail
[[ -n ${CI:-} ]] && exit 0

# shellcheck source=/dev/null
. "$CHEZMOI_WORKING_TREE/lib/install-status.sh"
step "Rectangle preferences"
errors=0
trap 'errors=$((errors + 1))' ERR
defaults write com.knollsoft.Rectangle SUAutomaticallyUpdate -bool true
defaults write com.knollsoft.Rectangle SUEnableAutomaticChecks -bool true
defaults write com.knollsoft.Rectangle allowAnyShortcut -bool true
defaults write com.knollsoft.Rectangle alternateDefaultShortcuts -bool true
defaults write com.knollsoft.Rectangle internalTilingNotified -bool true
defaults write com.knollsoft.Rectangle launchOnLogin -bool true
defaults write com.knollsoft.Rectangle moveCursorAcrossDisplays -int 1
defaults write com.knollsoft.Rectangle subsequentExecutionMode -int 1
defaults write com.knollsoft.Rectangle reflowTodo -dict keyCode -int 45 modifierFlags -int 786432
defaults write com.knollsoft.Rectangle toggleTodo -dict keyCode -int 11 modifierFlags -int 786432

trap - ERR
if ((errors)); then
  fail "$errors settings didn't apply" "bash $CHEZMOI_SOURCE_DIR/$CHEZMOI_SOURCE_FILE"
else
  ok
fi
