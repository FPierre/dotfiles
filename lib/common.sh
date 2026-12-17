# Shared helpers for install.sh / backup.sh (macOS + Linux). Sourced, not run.
# shellcheck shell=bash

DOTFILES="${DOTFILES:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)}"
DRY_RUN="${DRY_RUN:-0}"

if [ -t 1 ]; then B=$'\033[1m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; N=$'\033[0m'; else B='' G='' Y='' R='' N=''; fi
step() { printf '\n%s==> %s%s\n' "$B" "$*" "$N"; }
info() { printf '  %s\n' "$*"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*" >&2; }
die()  { printf '%s✗ %s%s\n' "$R" "$*" "$N" >&2; exit 1; }
has()  { command -v "$1" >/dev/null 2>&1; }

# run CMD...: execute, or only print it when DRY_RUN=1.
run() {
  if [ "$DRY_RUN" = 1 ]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi
}

# link SRC DEST: symlink DEST -> SRC. An existing different file/dir at DEST is
# moved into $BACKUP_DIR first, so nothing is ever lost.
link() {
  local src="$1" dest="$2"
  [ -e "$src" ] || { warn "missing in repo, skipped: ${src#"$DOTFILES"/}"; return 0; }
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then ok "${dest/#$HOME/~}"; return 0; fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    local bak="$BACKUP_DIR/${dest#"$HOME"/}"
    run mkdir -p "$(dirname "$bak")"
    run mv "$dest" "$bak"
    info "backed up old ${dest/#$HOME/~} -> ${bak/#$HOME/~}"
  fi
  run mkdir -p "$(dirname "$dest")"
  run ln -s "$src" "$dest"
  ok "${dest/#$HOME/~} -> ${src#"$DOTFILES"/}"
}

# merge_json SRC DEST: deep-merge the repo JSON into DEST (repo keys win).
# Used for files that apps also write to (Claude Code settings, which Orca
# fills with its own hooks), so they can't be plain symlinks.
merge_json() {
  local src="$1" dest="$2"
  has jq || { warn "jq missing, skipped merge into $dest"; return 0; }
  run mkdir -p "$(dirname "$dest")"
  if [ ! -s "$dest" ]; then run cp "$src" "$dest"; ok "${dest/#$HOME/~} (new)"; return 0; fi
  local tmp; tmp="$(mktemp)"
  if jq -s '.[0] * .[1]' "$dest" "$src" >"$tmp"; then
    if [ "$DRY_RUN" = 1 ]; then info "[dry-run] merge ${src#"$DOTFILES"/} into $dest"; rm -f "$tmp"
    else cat "$tmp" >"$dest"; rm -f "$tmp"; ok "${dest/#$HOME/~} (merged)"; fi
  else
    rm -f "$tmp"; warn "could not merge into $dest (invalid JSON?)"
  fi
}

# ---- Pieces shared by both OSes -------------------------------------------

link_common() {
  local espanso_dir="$1"   # OS-specific espanso config root
  link "$DOTFILES/common/git/gitconfig"          "$HOME/.gitconfig"
  link "$DOTFILES/common/git/ignore"             "$HOME/.config/git/ignore"
  link "$DOTFILES/common/starship/starship.toml" "$HOME/.config/starship.toml"
  link "$DOTFILES/common/espanso/config"         "$espanso_dir/config"
  link "$DOTFILES/common/espanso/match"          "$espanso_dir/match"
  merge_json "$DOTFILES/common/claude/settings.json"    "$HOME/.claude/settings.json"
  merge_json "$DOTFILES/common/claude/keybindings.json" "$HOME/.claude/keybindings.json"
}

install_claude_code() {
  if has claude || [ -x "$HOME/.local/bin/claude" ]; then ok "Claude Code already installed"; return 0; fi
  info "installing Claude Code (native installer, auto-updates)"
  if [ "$DRY_RUN" = 1 ]; then info "[dry-run] curl -fsSL https://claude.ai/install.sh | bash"
  else curl -fsSL https://claude.ai/install.sh | bash; fi
}

setup_secrets() {
  if [ -f "$HOME/.secrets" ]; then ok "~/.secrets exists"; return 0; fi
  if [ -f "$DOTFILES/config/private/secrets" ]; then
    run install -m 600 "$DOTFILES/config/private/secrets" "$HOME/.secrets"; ok "~/.secrets restored from config/private"
  else
    run install -m 600 "$DOTFILES/secrets.env.example" "$HOME/.secrets"
    warn "created ~/.secrets from the template: fill in real tokens"
  fi
}

# Restore keys/tokens from config/private/ (an encrypted backup copied back
# into the repo folder; never in git).
restore_private() {
  local p="$DOTFILES/config/private"
  [ -d "$p" ] || { info "no config/private/ folder, nothing to restore"; return 0; }
  [ -d "$p/ssh" ]   && run rsync -a "$p/ssh/" "$HOME/.ssh/"     && run chmod 700 "$HOME/.ssh" && run find "$HOME/.ssh" -type f -exec chmod 600 {} +
  [ -d "$p/gnupg" ] && run rsync -a "$p/gnupg/" "$HOME/.gnupg/" && run chmod 700 "$HOME/.gnupg" && run find "$HOME/.gnupg" -type f -exec chmod 600 {} +
  [ -d "$p/kube" ]  && run rsync -a "$p/kube/" "$HOME/.kube/"
  [ -f "$p/npmrc" ] && run install -m 600 "$p/npmrc" "$HOME/.npmrc"
  [ -f "$p/gitconfig.local" ] && [ ! -f "$HOME/.gitconfig.local" ] && run cp -p "$p/gitconfig.local" "$HOME/.gitconfig.local"
  [ -f "$p/espanso-work.yml" ] && run cp -p "$p/espanso-work.yml" "$DOTFILES/common/espanso/match/work.yml"
  git config --global user.email >/dev/null 2>&1 || warn "no git email: run  git config --file ~/.gitconfig.local user.email you@example.com"
  ok "private config restored"
}

backup_private() {
  local p="$DOTFILES/config/private"
  run mkdir -p "$p"
  [ -d "$HOME/.ssh" ]   && run rsync -a --delete --exclude .DS_Store "$HOME/.ssh/" "$p/ssh/"
  [ -d "$HOME/.gnupg" ] && run rsync -a --delete --exclude .DS_Store --exclude 'S.gpg-agent*' --exclude '*.lock' "$HOME/.gnupg/" "$p/gnupg/"
  [ -d "$HOME/.kube" ]  && run rsync -a --delete --exclude .DS_Store "$HOME/.kube/" "$p/kube/"
  [ -f "$HOME/.secrets" ] && run cp -p "$HOME/.secrets" "$p/secrets"
  [ -f "$HOME/.npmrc" ]   && run cp -p "$HOME/.npmrc" "$p/npmrc"
  [ -f "$HOME/.gitconfig.local" ] && run cp -p "$HOME/.gitconfig.local" "$p/gitconfig.local"
  [ -f "$DOTFILES/common/espanso/match/work.yml" ] && run cp -p "$DOTFILES/common/espanso/match/work.yml" "$p/espanso-work.yml"
  ok "copied to config/private/ (git-ignored): put it in an encrypted backup now"
}

backup_claude() {
  has jq || { warn "jq missing"; return 0; }
  local tmp; tmp="$(mktemp)"
  jq '{theme, modelSettings}' "$HOME/.claude/settings.json" >"$tmp" && run mv "$tmp" "$DOTFILES/common/claude/settings.json"
  [ -f "$HOME/.claude/keybindings.json" ] && run cp "$HOME/.claude/keybindings.json" "$DOTFILES/common/claude/keybindings.json"
  ok "Claude Code settings (theme, models, keybindings)"
}

# main_steps "default steps" "$@": run the steps named on the command line, or
# all default ones. Each step is a function named step_<name>.
main_steps() {
  local defaults="$1"; shift
  case "${1:-}" in -h|--help) usage; exit 0;; esac
  local steps="${*:-$defaults}" s
  for s in $steps; do
    declare -F "step_$s" >/dev/null || die "unknown step: $s (see --help)"
  done
  for s in $steps; do "step_$s"; done
  printf '\n%sDone.%s' "$B" "$N"
  [ -d "$BACKUP_DIR" ] && printf ' Replaced files were saved in %s.' "${BACKUP_DIR/#$HOME/~}"
  printf '\n'
}
