#!/usr/bin/env bash
# Pull this Linux machine's current settings back into the repo.
# Symlinked files are already live; this refreshes the rest.
#   ./backup.sh            everything except private
#   ./backup.sh private    also copy SSH/GPG/tokens to config/private/ (git-ignored)
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
L="$DOTFILES/linux"

usage() {
  cat <<'USAGE'
Steps (default order):
  dconf      full dconf dump (reference only, install uses linux/gnome.sh)
  code       VS Code extension list
  claude     Claude Code theme/model settings and keybindings
  packages   list apt/flatpak packages installed by hand but missing from linux/packages/
  private    SSH, GPG, kube, ~/.secrets, ~/.npmrc -> config/private/ (not default)
USAGE
}

# Drop recent files, calendar reminders and Wi-Fi/802.1X sections: the repo is public.
step_dconf() {
  step "dconf"
  has dconf || return 0
  run sh -c "dconf dump / | awk '
    /^\\[/ { skip = (\$0 ~ /^\\[org\\/gnome\\/nm-applet\\/eap\\//) }
    skip { next }
    /^(recently-opened|last-file|reminders-past|command-history|virtual-root)=/ { next }
    { print }' > '$L/config/dconf/dconf-settings.ini'"
  ok "linux/config/dconf/dconf-settings.ini"
}
step_code()   { step "VS Code"; has code && run sh -c "code --list-extensions > '$L/config/code/extensions.txt'" && ok "linux/config/code/extensions.txt"; }
step_claude() { step "Claude Code"; backup_claude; }

step_packages() {
  step "Packages"
  local listed; listed="$(grep -vE '^\s*(#|$)' "$L/packages/apt.txt")"
  local extra; extra="$(apt-mark showmanual 2>/dev/null | grep -vxF "$listed" | grep -vE '^(lib|linux-|gir1|pop-|system76)' || true)"
  [ -n "$extra" ] && { warn "manually installed apt packages not in linux/packages/apt.txt:"; printf '      %s\n' $extra; }
  if has flatpak; then
    extra="$(flatpak list --app --columns=application | grep -vxF "$(grep -vE '^\s*(#|$)' "$L/packages/flatpak.txt")" || true)"
    [ -n "$extra" ] && { warn "Flatpak apps not in linux/packages/flatpak.txt:"; printf '      %s\n' $extra; }
  fi
  return 0
}

step_private() { step "Private config"; backup_private; }

main_steps "dconf code claude packages" "$@"
echo; git -C "$DOTFILES" status --short
