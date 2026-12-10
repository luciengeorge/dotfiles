# dotfiles

macOS setup managed with [chezmoi](https://chezmoi.io). Secrets come from 1Password (personal account, `op://Private/dotfiles/<FIELD>`), never the repo.

## Install on a new Mac

### Before you start

- An Apple Silicon Mac (Homebrew lives in `/opt/homebrew`).
- Your Mac login password (Homebrew asks for it).
- A GitHub account and your personal 1Password account (`my.1password.com`, item `dotfiles` in vault `Private`). No access? Answer "no" to the secrets question and fill them in later.
- Power plugged in: the full run takes a while, mostly `brew bundle`.

### 1. Run one command

Open Terminal and paste:

```sh
curl -fsSL https://raw.githubusercontent.com/luciengeorge/dotfiles/main/bootstrap.sh | bash
```

Each step prints a blue `==>` header, and installs show their own output, so you can follow along.

### 2. Answer the prompts

They come in this order. Everything else runs on its own.

| Step | What you do |
| --- | --- |
| Xcode Command Line Tools | Click Install in the popup, wait, press enter in Terminal |
| Homebrew | Type your Mac password, press enter to confirm |
| GitHub login | Copy the code shown, press enter, approve in the browser |
| 1Password | Open the app, sign in, turn on Settings > Developer > Integrate with 1Password CLI, press enter. If it keeps asking: allow Terminal under Privacy & Security > Full Disk Access (macOS blocks `op` from reading 1Password's settings), restart Terminal, rerun |
| "Pull secrets from 1Password" | `y` (or `n` to leave secrets as `REPLACE_ME`) |
| Touch ID / 1Password approval | Approve when `op` asks to read the secrets |

### 3. Wait for the install

The Obsidian vault (private repo) is cloned to `~/obsidian` with a hook that pushes each commit. The repo is cloned to `~/src/luciengeorge/dotfiles`, the config files are linked into `~`, then these run in order:

1. Vite+ (node, npm, pnpm)
2. `brew bundle` from `Brewfile` (apps and CLIs), retried for dropped downloads; Xcode's license is accepted when it arrives
3. Non-Homebrew macOS apps (`GotEmail`, `Wonder`) and Sublime Package Control
4. macOS settings: appearance, keyboard and shortcuts, trackpad, menu bar, hot corners, Dock, Finder. Dock apps that aren't installed yet are added on a later `chezmoi apply`, once they are
5. Global npm / pnpm / bun / uv packages from `packages/*.txt`
6. Ruby from `~/.rbenv/version` (compiles, a few minutes)
7. Agent skills from `skills/skill-lock.json`
8. `treg` CLI and agent skill
9. Claude plugins and marketplaces
10. gh extensions

Before any of that, it updates Command Line Tools left over from an older macOS, and if `op` can't sign in it says why (and fixes a hand-added `op` account).

No step stops the others. It ends with a summary: ✓ or ✗ per step, each ✗ with its fix. Failed installs (Brewfile, extra apps, packages, Ruby, skills, plugins, gh extensions) run again on every `chezmoi apply` until they work, and every `chezmoi apply` that runs a step prints the summary too.

### 4. After install

- Open a new terminal so the shell config loads.
- Log out and back in so key repeat takes effect.
- Wallpaper: System Settings > Wallpaper > The Cliffs (macOS downloads it). Screen saver: an aerial.
- Sign in to the apps you use (1Password, Slack, Chrome, Claude, etc.).
- Obsidian: open `~/obsidian` as a vault, then log in again to the Garmin and Strava plugins (their tokens aren't in git).
- SSH: create a key (or use 1Password's SSH agent), add it to GitHub as an auth and a signing key, then add it to `home/dot_config/git/allowed_signers`.

### If something fails

| Problem | Fix |
| --- | --- |
| A ✗ in the summary | Do its fix line, then `chezmoi apply` (or the one-liner again if it stopped before cloning the repo) |
| Said no to secrets, want them now | `chezmoi init --prompt`, answer `y`, then `chezmoi apply` |
| A secret is `REPLACE_ME` | Check the field exists in the 1Password `dotfiles` item, then `chezmoi apply` |
| Mac had a previous user | Before you start: System Settings > Privacy & Security > App Management and Full Disk Access, turn on Terminal (otherwise macOS blocks Homebrew from taking over their apps and `op` from seeing 1Password). Then it's handled: their Homebrew is taken over and updated (asks for your password), old Command Line Tools updated, apps already in `/Applications` adopted, or replaced if Homebrew can't adopt them. After: `brew upgrade` for their outdated packages, `brew bundle cleanup --file=~/src/luciengeorge/dotfiles/Brewfile --force` to remove what isn't in the Brewfile |

### Keep it up to date

- Pull and apply changes from the repo: `chezmoi update`
- Install scripts re-run only when their lists change (`Brewfile`, `packages/*.txt`, `~/.rbenv/version`, etc.).

## Layout

| Path | What |
| --- | --- |
| `home/` | chezmoi source (`.chezmoiroot`) |
| `home/dot_zshrc`, `home/dot_config/zsh/` | shell, aliases, secrets (template) |
| `home/dot_claude/`, `home/dot_codex/`, `home/dot_config/opencode/` | agent config, skills, hooks |
| `app-settings/`, `home/.chezmoitemplates/claude-mcp-servers.json` | Cursor CLI and T3 Code settings, Claude MCP servers; merged into the apps' own files by `run_onchange_after_19-app-settings.sh.tmpl` |
| `home/dot_codex/modify_private_config.toml` | merges managed MCP servers into Codex's config |
| `home/.chezmoitemplates/` | shared templates (`op` secret helper, Codex config) |
| `home/.chezmoiscripts/` | install scripts |
| `Brewfile`, `packages/`, `skills/` | what gets installed |
| `grok-bot/` | Grok Bot fleet templates and setup prompt (not applied by chezmoi) |

## Day to day

- Plain files are symlinked to this repo, so edits land here directly.
- `private_` and template files are copies. After an app rewrites one (Claude `settings.json`, Warp `settings.toml`), run `chezmoi re-add`.
- Cursor CLI and T3 Code settings: only the keys in `app-settings/` are synced, and the next `chezmoi apply` after editing one merges it into the app's file. Logins, history and new app defaults stay out of the repo, so chezmoi doesn't ask about these files. To keep a setting changed in the app, copy it into `app-settings/`.
- New secret: add a field to the `dotfiles` 1Password item, reference it with `{{ includeTemplate "op" (dict "ctx" . "field" "NAME") }}`.
- T3 Code threads (plus the Claude and Codex sessions they resume) aren't in this repo. Move them with `t3-backup` on the old Mac, then `t3-backup restore` on the new one with T3 quit. Archives go to iCloud Drive `Backups/t3`; the newest 3 are kept.
- macOS settings (appearance, keyboard, trackpad, hot corners, Dock, Finder) live in `home/.chezmoiscripts/run_onchange_after_17-macos-defaults.sh`. Editing it reapplies on the next `chezmoi apply`. Find a setting's key with `defaults read <domain>` before and after changing it in System Settings.
- Desktop widgets: after changing them, run `desktop-widgets save`. It stores the layout in 1Password (item "dotfiles desktop widgets"), since it includes the Weather location. `chezmoi apply` restores it when the saved copy changes. Both need Full Disk Access for the terminal; widgets from apps not installed yet won't show.
- Machine-only shell config: `~/.config/zsh/local.zsh` (not tracked).
- Refresh lists: `brew bundle dump --describe --force`, `npm ls -g`, `cp ~/.agents/.skill-lock.json skills/` (trim to `source*`/`skillPath`).
