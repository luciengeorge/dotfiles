#!/bin/bash
set -uo pipefail
[[ -n ${CI:-} ]] && exit 0

# shellcheck source=/dev/null
. "$CHEZMOI_WORKING_TREE/lib/install-status.sh"
step "macOS settings"
errors=0
trap 'errors=$((errors + 1))' ERR

# Appearance: light, no auto switching
defaults delete NSGlobalDomain AppleInterfaceStyle 2>/dev/null || true
defaults write NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically -bool false
defaults write NSGlobalDomain NSGlassTintAmount -float 0.5

# Keyboard: fastest repeat, shortest delay, Tab moves through all controls (repeat needs a logout)
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2
defaults write com.apple.HIToolbox AppleFnUsageType -int 1

# Shortcuts off: Spotlight (Raycast), screenshots (CleanShot), input source switching
hotkey_off() {
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" \
    "<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>$2</integer><integer>$3</integer><integer>$4</integer></array></dict></dict>"
}
hotkey_off 64 32 49 1048576
hotkey_off 65 32 49 1572864
hotkey_off 28 51 20 1179648
hotkey_off 29 51 20 1441792
hotkey_off 30 52 21 1179648
hotkey_off 31 52 21 1441792
hotkey_off 184 53 23 1179648
hotkey_off 60 32 49 262144
hotkey_off 61 32 49 786432

# Trackpad: tap to click
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true

# Menu bar: Wi-Fi, Bluetooth, Battery, Focus, clock with weekday and AM/PM; no Siri icon
for item in WiFi Bluetooth Battery FocusModes Clock BentoBox-0; do
  defaults write com.apple.controlcenter "NSStatusItem VisibleCC $item" -bool true
done
defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true
defaults write com.apple.menuextra.clock ShowAMPM -bool true
defaults write com.apple.Siri StatusMenuVisible -bool false
defaults write com.apple.Siri VoiceTriggerUserEnabled -bool false

# Windows: no macOS tiling (Rectangle does it), no minimise on title bar double-click
defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool false
defaults write com.apple.WindowManager EnableTopTilingByEdgeDrag -bool false
defaults write com.apple.WindowManager EnableTilingOptionAccelerator -bool false
defaults write com.apple.WindowManager HideDesktop -bool true
defaults write NSGlobalDomain AppleMiniaturizeOnDoubleClick -bool false

# Hot corners: 2 Mission Control, 4 Desktop, 11 Launchpad, 13 Lock Screen
defaults write com.apple.dock wvous-tl-corner -int 11
defaults write com.apple.dock wvous-tl-modifier -int 0
defaults write com.apple.dock wvous-tr-corner -int 13
defaults write com.apple.dock wvous-tr-modifier -int 0
defaults write com.apple.dock wvous-bl-corner -int 2
defaults write com.apple.dock wvous-bl-modifier -int 0
defaults write com.apple.dock wvous-br-corner -int 4
defaults write com.apple.dock wvous-br-modifier -int 0

# Dock (its apps are set in 18-dock)
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 23
defaults write com.apple.dock magnification -bool true
defaults write com.apple.dock largesize -int 128
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock show-process-indicators -bool true


# Finder: column view, new windows open Documents, drives on desktop, empty Trash after 30 days
defaults write com.apple.finder FXPreferredViewStyle -string clmv
defaults write com.apple.finder NewWindowTarget -string PfDo
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true
defaults write com.apple.finder ShowRemovableMediaOnDesktop -bool true
defaults write com.apple.finder FXRemoveOldTrashItems -bool true

/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
killall Dock Finder SystemUIServer ControlCenter 2>/dev/null || true

trap - ERR
if ((errors)); then
  fail "$errors settings didn't apply" "bash $CHEZMOI_SOURCE_DIR/$CHEZMOI_SOURCE_FILE"
else
  ok
fi
