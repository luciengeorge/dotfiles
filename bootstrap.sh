#!/bin/bash
# New Mac, one command: see README
set -euo pipefail
# eval, not `source <(...)`: macOS's bash 3.2 silently sources nothing from a process substitution
eval "$(curl -fsSL https://raw.githubusercontent.com/luciengeorge/dotfiles/main/lib/install-status.sh)"
rm -f "$DOTFILES_STATUS"

step "Xcode Command Line Tools"
xcode-select -p >/dev/null 2>&1 || { xcode-select --install; read -rp "Press enter once Command Line Tools are installed" </dev/tty; }
clt=$(pkgutil --pkg-info=com.apple.pkg.CLTools_Executables 2>/dev/null | awk '/^version:/ {print $2}' || true)
macos=$(sw_vers -productVersion)
# Until macOS 26, Command Line Tools were numbered one ahead of macOS (CLT 16 for macOS 15)
want=${macos%%.*}
((want < 26)) && want=$((want + 1))
if [[ -n $clt && ${clt%%.*} -lt $want ]]; then
  # Left over from an older macOS: Homebrew refuses to build with them
  echo "Command Line Tools $clt are older than macOS $macos, updating (asks for your password)"
  label=$(softwareupdate --list 2>/dev/null | sed -n 's/^\* Label: \(Command Line Tools.*\)$/\1/p' | sort -V | tail -1 || true)
  if [[ -n $label ]] && sudo softwareupdate --install "$label"; then
    ok "updated ($label)"
  else
    fail "$clt is older than macOS $macos and the update failed" "System Settings > General > Software Update"
  fi
else
  ok "$clt"
fi

step "Homebrew"
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty
else
  # Used Mac: brew may belong to another account, and an old brew crashes on a newer macOS
  [[ -w /opt/homebrew ]] || sudo chown -R "$(whoami):admin" /opt/homebrew
  git -C /opt/homebrew fetch -q origin
  git -C /opt/homebrew remote set-head origin --auto >/dev/null
  git -C /opt/homebrew reset -q --hard origin/HEAD
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
ok

step "gh, chezmoi, 1Password"
# </dev/null: with curl | bash, brew would otherwise read the rest of this script as input
brew install gh chezmoi jq </dev/null
brew install --cask 1password-cli </dev/null
if brew install --cask --adopt 1password </dev/null; then
  ok
else
  fail "couldn't take over the 1Password app already installed" "System Settings > Privacy & Security > App Management: turn on Terminal, then brew install --cask --adopt 1password"
fi

step "GitHub login"
gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web </dev/tty
gh auth setup-git
ok

step "1Password CLI"
removed_manual=
until op vault list >/dev/null 2>&1; do
  manual=$(op account list --format=json 2>/dev/null | jq -r '.[] | .shorthand // empty' || true)
  if [[ -n $manual && -z $removed_manual ]]; then
    # An account added with `op account add` signs in one terminal at a time, so the rest of the install can't use it
    echo "Removing the account added to op by hand ($manual), so op signs in through the 1Password app instead"
    for account in $manual; do
      op signout --account "$account" --forget 2>/dev/null || op account forget "$account" || true
    done
    removed_manual=1
    continue
  fi
  if grep -q 'operation not permitted' <<<"$(op vault list --debug 2>&1)"; then
    fail "macOS blocks Terminal from reading 1Password's settings" "Full Disk Access (opened for you): turn on Terminal, quit Terminal (⌘Q), reopen it, run the install command again"
    open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    summary
    exit 1
  fi
  op vault list 2>&1 >/dev/null | tail -1 || true
  read -rp "Open 1Password, unlock it, turn on Settings > Developer > Integrate with 1Password CLI, then press enter" </dev/tty
done
ok

step "Obsidian vault -> ~/obsidian"
if [[ ! -d "$HOME/obsidian/.git" ]]; then
  gh repo clone luciengeorge/obsidian "$HOME/obsidian"
  printf '#!/bin/sh\ngit push -q origin HEAD >/dev/null 2>&1 &\n' > "$HOME/obsidian/.git/hooks/post-commit"
  chmod +x "$HOME/obsidian/.git/hooks/post-commit"
fi
ok

step "dotfiles -> ~/src/luciengeorge/dotfiles (then installs everything, takes a while)"
chezmoi init --apply --source "$HOME/src/luciengeorge/dotfiles" luciengeorge </dev/tty \
  || fail "chezmoi stopped before the end" "chezmoi apply"
# Normally printed by the last chezmoi script; this catches a run that stopped early
summary
printf '\n\033[1;34m==> %s\033[0m\n' "Done. Open a new terminal."
