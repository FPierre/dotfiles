#!/usr/bin/env bash
# macOS setup. Re-runnable: every step skips what is already done.
#   ./install.sh                 everything, in order
#   ./install.sh link prefs      only some steps
#   DRY_RUN=1 ./install.sh link  print what would change
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
M="$DOTFILES/macos"

usage() {
  cat <<'EOF'
Steps (default order):
  xcode     Xcode Command Line Tools
  brew      Homebrew
  packages  everything in macos/Brewfile (CLIs, apps, App Store apps)
  apps      Orca and Claude Code (official installers)
  link      symlink configs (zsh, git, starship, warp, espanso, raycast) + Claude settings
  prefs     import app preferences (iTerm2, BetterDisplay, Rectangle), Warp as default terminal
  node      Node.js + pnpm through Volta
  macos     macOS defaults (keyboard, trackpad, Finder, Dock...) and Dock layout
  secrets   ~/.secrets from config/private or the template
  private   restore SSH/GPG/kube/npmrc from config/private/ (if present)
EOF
}

step_xcode() {
  step "Xcode Command Line Tools"
  if xcode-select -p >/dev/null 2>&1; then ok "installed"; return; fi
  run xcode-select --install || true
  info "finish the install dialog, then re-run ./install.sh"; exit 0
}

step_brew() {
  step "Homebrew"
  if ! has brew && [ ! -x /opt/homebrew/bin/brew ]; then
    run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
  ok "$(brew --version 2>/dev/null | head -1)"
}

step_packages() {
  step "Brewfile"
  has mas && ! mas account >/dev/null 2>&1 && warn "not signed in to the App Store: App Store apps may fail (sign in, then re-run: ./install.sh packages)"
  run brew bundle --file="$M/Brewfile" || warn "some packages failed, see above (re-run to retry)"
}

step_apps() {
  step "Orca"
  if [ -d /Applications/Orca.app ]; then ok "already installed (updates itself)"; else
    local arch dmg mnt; arch="$( [ "$(uname -m)" = arm64 ] && echo arm64 || echo x64)"
    dmg="$(mktemp -d)/orca.dmg"
    run curl -fL -o "$dmg" "https://github.com/stablyai/orca/releases/latest/download/orca-macos-$arch.dmg"
    if [ "$DRY_RUN" != 1 ]; then
      mnt="$(hdiutil attach -nobrowse -readonly "$dmg" | awk -F'\t' '/\/Volumes\//{print $NF}')"
      cp -R "$mnt/Orca.app" /Applications/
      hdiutil detach "$mnt" >/dev/null
    fi
    ok "Orca installed"
  fi
  step "Claude Code"
  install_claude_code
}

step_link() {
  step "Link configs"
  link "$M/config/zsh/zshrc"    "$HOME/.zshrc"
  link "$M/config/zsh/zprofile" "$HOME/.zprofile"
  link "$M/config/zsh/zshenv"   "$HOME/.zshenv"
  link_common "$HOME/Library/Application Support/espanso"
  link "$M/config/warp/settings.toml" "$HOME/.warp/settings.toml"
  link "$M/config/warp/themes"        "$HOME/.warp/themes"
  link "$M/config/raycast/scripts"    "$HOME/Raycast scripts"
  if has brew; then
    local nanorc; nanorc="include \"$(brew --prefix)/share/nano/*.nanorc\""
    grep -qxF "$nanorc" "$HOME/.nanorc" 2>/dev/null || { run sh -c "echo '$nanorc' >> '$HOME/.nanorc'"; ok "~/.nanorc syntax highlighting"; }
  fi
}

# import_prefs DOMAIN PLIST APP: load exported preferences while the app is closed.
import_prefs() {
  local domain="$1" plist="$2" app="$3"
  [ -f "$plist" ] || { warn "missing $plist"; return; }
  run osascript -e "tell application \"$app\" to quit" >/dev/null 2>&1 || true
  run defaults import "$domain" "$plist"
  ok "$app"
}

step_prefs() {
  step "App preferences"
  import_prefs com.googlecode.iterm2       "$M/config/iterm2/com.googlecode.iterm2.plist" iTerm2
  import_prefs pro.betterdisplay.BetterDisplay "$M/config/betterdisplay/BetterDisplay.plist" BetterDisplay
  import_prefs com.knollsoft.Rectangle     "$M/config/rectangle/Rectangle.plist" Rectangle
  if has duti && [ -d /Applications/Warp.app ]; then
    for uti in public.unix-executable public.shell-script public.script; do run duti -s dev.warp.Warp-Stable "$uti" all; done
    ok "Warp is the default terminal"
  fi
  info "Raycast: Settings > Advanced > Import > macos/config/raycast/raycast.rayconfig (asks its password)"
  info "Raycast: Settings > Extensions > Script Commands > add ~/Raycast scripts"
}

step_node() {
  step "Node.js (Volta)"
  export VOLTA_HOME="$HOME/.volta" PATH="$HOME/.volta/bin:$PATH"
  has volta || { warn "volta missing (packages step)"; return; }
  has node || run volta install node
  run volta install pnpm
  ok "node $(node --version 2>/dev/null)"
}

step_macos() {
  step "macOS defaults"
  run bash "$M/defaults.sh"
  step "Dock"
  run bash "$M/dock.sh"
}

step_secrets() { step "Secrets"; setup_secrets; }
step_private() { step "Private config"; restore_private; }

main_steps "xcode brew packages apps link prefs node macos secrets private" "$@"
