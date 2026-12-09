# shellcheck shell=bash
# Sourced by bootstrap.sh and the chezmoi scripts: each step records ok/fail, `summary` prints them at the end.
DOTFILES_STATE=$HOME/.local/state/dotfiles
DOTFILES_STATUS=$DOTFILES_STATE/install-status
mkdir -p "$DOTFILES_STATE"

step() {
  STEP=$1
  printf '\n\033[1;34m==> %s\033[0m\n' "$STEP"
}
ok() { printf 'ok\t%s\t%s\t\n' "$STEP" "${1:-}" >>"$DOTFILES_STATUS"; }
fail() {
  printf 'fail\t%s\t%s\t%s\n' "$STEP" "$1" "${2:-}" >>"$DOTFILES_STATUS"
  printf '\033[31m✗ %s\033[0m\n' "$1" >&2
}

# A failed step writes a new value to its marker; the script's template includes it, so the changed script
# runs again on the next chezmoi apply. Success leaves the marker as is, so the step doesn't run again.
retry_next_apply() { echo "$(date +%s)-$RANDOM" >"$DOTFILES_STATE/retry-$1"; }

summary() {
  [[ -s $DOTFILES_STATUS ]] || return 0
  printf '\n\033[1;34m==> Summary\033[0m\n'
  while IFS=$'\t' read -r status name detail retry; do
    if [[ $status == ok ]]; then
      printf '\033[32m✓\033[0m %s%s\n' "$name" "${detail:+: $detail}"
    else
      printf '\033[31m✗\033[0m %s: %s\n' "$name" "$detail"
      [[ -n $retry ]] && printf '    fix: %s\n' "$retry"
    fi
  done <"$DOTFILES_STATUS"
  rm -f "$DOTFILES_STATUS"
}
