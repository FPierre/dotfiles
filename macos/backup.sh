#!/usr/bin/env bash
# Pull this Mac's current settings back into the repo.
# Symlinked files (zsh, git, starship, warp, espanso, raycast scripts) are
# already live; this refreshes everything that can't be a symlink.
#   ./backup.sh            everything except private
#   ./backup.sh private    also copy SSH/GPG/tokens to config/private/ (git-ignored)
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
M="$DOTFILES/macos"

usage() {
  cat <<'EOF'
Steps (default order):
  prefs      export iTerm2, BetterDisplay, Rectangle preferences
  claude     Claude Code theme/model settings and keybindings
  packages   inventories + list what's installed but missing from the Brewfile
  private    SSH, GPG, kube, ~/.secrets, ~/.npmrc -> config/private/ (not default)
EOF
}

export_prefs() {
  local domain="$1" plist="$2"
  run defaults export "$domain" "$plist"
  run plutil -convert xml1 "$plist"   # readable diffs
  ok "${plist#"$DOTFILES"/}"
}

# Drop license hashes, display serials/UUIDs and window positions before
# the plist lands in the public repo.
scrub_plist() {
  local plist="$1" pattern="$2"
  run /usr/bin/python3 - "$plist" "$pattern" <<'PY'
import plistlib, re, sys
path, pattern = sys.argv[1], re.compile(sys.argv[2])
with open(path, "rb") as f: data = plistlib.load(f)
data = {k: v for k, v in data.items() if not pattern.search(k)}
with open(path, "wb") as f: plistlib.dump(data, f)
PY
}

SCRUB_KEYS='^(Paddle|SU|NSWindow Frame|NSNavPanel)|^(storedIdentifiers|currentColorProfileURL|factoryColorProfileURL|uuid)@'

step_prefs() {
  step "App preferences"
  export_prefs com.googlecode.iterm2           "$M/config/iterm2/com.googlecode.iterm2.plist"
  export_prefs pro.betterdisplay.BetterDisplay "$M/config/betterdisplay/BetterDisplay.plist"
  scrub_plist "$M/config/betterdisplay/BetterDisplay.plist" "$SCRUB_KEYS"
  export_prefs com.knollsoft.Rectangle         "$M/config/rectangle/Rectangle.plist"
  info "Raycast: Settings > Advanced > Export over macos/config/raycast/raycast.rayconfig"
}

step_claude() { step "Claude Code"; backup_claude; }

step_packages() {
  step "Packages"
  has brew || { warn "brew missing"; return; }
  run sh -c "brew list --formula > '$M/inventory/brew-formulae.txt'"
  run sh -c "brew list --cask > '$M/inventory/brew-casks.txt'"
  has mas && run sh -c "mas list > '$M/inventory/mas-apps.txt'"
  ok "macos/inventory/ refreshed"
  local extra
  extra="$(brew bundle cleanup --file="$M/Brewfile" 2>/dev/null | grep -vE '^(Would|Run)' || true)"
  if [ -n "$extra" ]; then
    warn "installed but not in macos/Brewfile (add the ones you want to keep):"
    printf '%s\n' "$extra" | sed 's/^/      /'
  else
    ok "Brewfile covers everything installed"
  fi
  local missing=() app id
  for app in /Applications/*.app; do
    app="$(basename "$app" .app)"
    case "$app" in Safari|Utilities|Orca|Falcon|"Iru Self Service") continue;; esac
    grep -qiF "\"${app}\"" "$M/Brewfile" && continue
    id="$(mdls -raw -name kMDItemAppStoreAdamID "/Applications/$app.app" 2>/dev/null || true)"
    [ -n "$id" ] && [ "$id" != "(null)" ] && grep -q "id: $id\$" "$M/Brewfile" && continue
    grep -qiF "$(echo "$app" | tr '[:upper:] ' '[:lower:]-')" "$M/Brewfile" && continue
    missing+=("$app")
  done
  [ ${#missing[@]} -gt 0 ] && warn "apps in /Applications with no obvious Brewfile entry: ${missing[*]}"
  return 0
}

step_private() { step "Private config"; backup_private; }

main_steps "prefs claude packages" "$@"
echo; git -C "$DOTFILES" status --short
