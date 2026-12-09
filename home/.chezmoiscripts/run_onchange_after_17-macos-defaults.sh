#!/bin/bash
set -euo pipefail
[[ -n ${CI:-} ]] && exit 0

printf '\n\033[1;34m==> %s\033[0m\n' "macOS settings"
eval "$(/opt/homebrew/bin/brew shellenv)"

# Appearance: light, no auto switching
defaults delete NSGlobalDomain AppleInterfaceStyle 2>/dev/null || true
defaults write NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically -bool false

# Keyboard: fastest repeat, shortest delay, Tab moves through all controls (repeat needs a logout)
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2

# Trackpad: tap to click
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true

# Hot corners: 2 Mission Control, 4 Desktop, 11 Launchpad, 13 Lock Screen
defaults write com.apple.dock wvous-tl-corner -int 11
defaults write com.apple.dock wvous-tl-modifier -int 0
defaults write com.apple.dock wvous-tr-corner -int 13
defaults write com.apple.dock wvous-tr-modifier -int 0
defaults write com.apple.dock wvous-bl-corner -int 2
defaults write com.apple.dock wvous-bl-modifier -int 0
defaults write com.apple.dock wvous-br-corner -int 4
defaults write com.apple.dock wvous-br-modifier -int 0

# Dock
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 23
defaults write com.apple.dock magnification -bool true
defaults write com.apple.dock largesize -int 128
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock show-process-indicators -bool true

apps=(
  "/System/Applications/App Store.app"
  "/Applications/Spark Desktop.app"
  "/Applications/GotEmail.app"
  "/Applications/Google Chrome.app"
  "/System/Applications/Messages.app"
  "/Applications/Spotify.app"
  "/System/Applications/Photos.app"
  "/System/Applications/Reminders.app"
  "/System/Applications/Notes.app"
  "/Applications/Notion Calendar.app"
  "/Applications/Notion.app"
  "/Applications/Slack.app"
  "/Applications/WhatsApp.app"
  "/Applications/T3 Code (Beta).app"
  "/Applications/Cursor.app"
  "/Applications/Warp.app"
  "/Applications/Obsidian.app"
  "/Applications/Figma.app"
  "/Applications/Linear.app"
  "/Applications/Paper.app"
  "/Applications/Claude.app"
  "/Applications/Wispr Flow.app"
  "/Applications/Grok Bot.app"
  "/System/Applications/Stocks.app"
  "/System/Applications/TV.app"
  "/Applications/1Password.app"
  "/System/Applications/System Settings.app"
)
dockutil --remove all --no-restart >/dev/null
for app in "${apps[@]}"; do
  if [[ -e $app ]]; then
    dockutil --add "$app" --no-restart >/dev/null
  else
    echo "dock: skipped missing $app" >&2
  fi
done

# Finder: column view, new windows open Documents
defaults write com.apple.finder FXPreferredViewStyle -string clmv
defaults write com.apple.finder NewWindowTarget -string PfDo
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true

killall Dock Finder SystemUIServer 2>/dev/null || true
