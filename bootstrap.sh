#!/bin/bash
# New Mac, one command: see README
set -euo pipefail
step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

step "Xcode Command Line Tools"
xcode-select -p >/dev/null 2>&1 || { xcode-select --install; read -rp "Press enter once Command Line Tools are installed" </dev/tty; }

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

step "gh, chezmoi, 1Password"
# </dev/null: with curl | bash, brew would otherwise read the rest of this script as input
brew install gh chezmoi </dev/null
brew install --cask 1password-cli </dev/null
brew install --cask --adopt 1password </dev/null \
  || echo "warning: couldn't take over the existing 1Password app (allow Terminal in System Settings > Privacy & Security > App Management). Continuing." >&2

step "GitHub login"
gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web </dev/tty
gh auth setup-git

step "1Password CLI"
until op vault list >/dev/null; do
  echo "If this repeats: allow Terminal in System Settings > Privacy & Security > Full Disk Access, then quit and reopen Terminal."
  read -rp "Open 1Password, sign in, enable Settings > Developer > Integrate with 1Password CLI, then press enter" </dev/tty
done

step "Obsidian vault -> ~/obsidian"
if [[ ! -d "$HOME/obsidian/.git" ]]; then
  gh repo clone luciengeorge/obsidian "$HOME/obsidian"
  printf '#!/bin/sh\ngit push -q origin HEAD >/dev/null 2>&1 &\n' > "$HOME/obsidian/.git/hooks/post-commit"
  chmod +x "$HOME/obsidian/.git/hooks/post-commit"
fi

step "dotfiles -> ~/src/luciengeorge/dotfiles (then installs everything, takes a while)"
chezmoi init --apply --source "$HOME/src/luciengeorge/dotfiles" luciengeorge </dev/tty
step "Done. Open a new terminal."
