#!/usr/bin/env bash
# Linux setup (Pop!_OS / Ubuntu 24.04, amd64). Re-runnable.
#   ./install.sh                 everything, in order
#   ./install.sh link gnome      only some steps
#   DRY_RUN=1 ./install.sh link  print what would change
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/lib/common.sh"
L="$DOTFILES/linux"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo DEBIAN_FRONTEND=noninteractive"
export DEBIAN_FRONTEND=noninteractive   # no tzdata/debconf prompts

usage() {
  cat <<'EOF'
Steps (default order):
  repos     apt sources: fish, alacritty, git, GitHub CLI, Brave, VS Code, TablePlus
  packages  apt packages (linux/packages/apt.txt) + Flatpak apps (flatpak.txt)
  apps      Orca, Claude Code, Espanso, bottom (btm), Starship
  node      fnm + Node + yarn/pnpm + global CLIs (node-globals.txt)
  link      symlink configs (fish, alacritty, git, starship, espanso, VS Code...), Claude settings, /etc/hosts
  shell     fish as default shell, fisher plugins, completions
  gnome     GNOME settings and shortcuts (linux/gnome.sh)
  secrets   ~/.secrets from config/private or the template
  private   restore SSH/GPG/kube/npmrc from config/private/ (if present)
EOF
}

list() { grep -vE '^\s*(#|$)' "$1"; }

# add_apt_source NAME KEY_URL "deb line with {key}"
add_apt_source() {
  local name="$1" key_url="$2" line="$3" key="/etc/apt/keyrings/$1.gpg"
  if [ -f "/etc/apt/sources.list.d/$name.list" ]; then ok "$name"; return; fi
  run $SUDO install -d -m 755 /etc/apt/keyrings
  if [ "$DRY_RUN" = 1 ]; then info "[dry-run] add apt source $name"; return; fi
  curl -fsSL "$key_url" | gpg --dearmor | $SUDO tee "$key" >/dev/null
  $SUDO chmod go+r "$key"
  echo "${line//\{key\}/$key}" | $SUDO tee "/etc/apt/sources.list.d/$name.list" >/dev/null
  ok "$name"
}

# install_github_deb OWNER/REPO ASSET_REGEX: latest release .deb from GitHub
install_github_deb() {
  local repo="$1" pattern="$2" url tmp
  url="$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest" \
    | jq -r --arg p "$pattern" '.assets[] | select(.name | test($p)) | .browser_download_url' | head -1)"
  [ -n "$url" ] || { warn "no asset matching $pattern in $repo"; return 1; }
  tmp="$(mktemp -d)/$(basename "$url")"
  run curl -fsSL -o "$tmp" "$url"
  run $SUDO apt-get install -y "$tmp"
  ok "$repo ($(basename "$url"))"
}

step_repos() {
  step "apt sources"
  run $SUDO apt-get update -q
  run $SUDO apt-get install -y -q software-properties-common curl gpg jq ca-certificates
  run $SUDO add-apt-repository -y -n ppa:fish-shell/release-4
  run $SUDO add-apt-repository -y -n ppa:aslatter/ppa
  run $SUDO add-apt-repository -y -n ppa:git-core/ppa
  add_apt_source github-cli https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    "deb [arch=amd64 signed-by={key}] https://cli.github.com/packages stable main"
  add_apt_source brave-browser https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg \
    "deb [arch=amd64 signed-by={key}] https://brave-browser-apt-release.s3.brave.com/ stable main"
  add_apt_source vscode https://packages.microsoft.com/keys/microsoft.asc \
    "deb [arch=amd64 signed-by={key}] https://packages.microsoft.com/repos/code stable main"
  add_apt_source tableplus https://deb.tableplus.com/apt.tableplus.com.gpg.key \
    "deb [arch=amd64 signed-by={key}] https://deb.tableplus.com/debian/24 tableplus main"
  run $SUDO apt-get update -q
}

step_packages() {
  step "apt packages"
  local pkgs=() p
  while read -r p; do
    if apt-cache show "$p" >/dev/null 2>&1; then pkgs+=("$p"); else warn "not available here, skipped: $p"; fi
  done < <(list "$L/packages/apt.txt")
  run $SUDO apt-get install -y "${pkgs[@]}"
  step "Flatpak apps"
  has flatpak || { warn "flatpak missing"; return; }
  run flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
    || { warn "could not add Flathub, Flatpak apps skipped"; return 0; }
  # shellcheck disable=SC2046
  run flatpak install -y --noninteractive flathub $(list "$L/packages/flatpak.txt") \
    || warn "some Flatpak apps failed (re-run: ./install.sh packages)"
}

step_apps() {
  step "Apps"
  dpkg -s orca-ide >/dev/null 2>&1 && ok "orca" || install_github_deb stablyai/orca '^orca-ide_.*_amd64\.deb$' || true
  install_claude_code
  if has espanso; then ok "espanso"; else
    local flavor=x11; [ "${XDG_SESSION_TYPE:-}" = wayland ] && flavor=wayland
    install_github_deb espanso/espanso "^espanso-debian-$flavor-amd64\.deb$" || true
    has espanso && run espanso service register || true
  fi
  has btm || install_github_deb ClementTsang/bottom '^bottom_[0-9.]+-?[0-9]*_amd64\.deb$' || true
  if has starship; then ok "starship"; else run sh -c 'curl -fsSL https://starship.rs/install.sh | sh -s -- -y'; fi
}

step_node() {
  step "Node.js (fnm)"
  export PATH="$HOME/.local/share/fnm:$PATH"
  has fnm || run sh -c 'curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell'
  has fnm || { [ "$DRY_RUN" = 1 ] && return; warn "fnm missing"; return; }
  eval "$(fnm env)"
  run fnm install --lts
  run fnm default lts-latest
  eval "$(fnm env)"
  node --version >/dev/null 2>&1 || { warn "node does not run (missing libatomic1?), skipped global CLIs"; return 0; }
  run npm install -g yarn pnpm || warn "yarn/pnpm install failed"
  # shellcheck disable=SC2046
  run npm install -g $(list "$L/packages/node-globals.txt") || warn "some global CLIs failed"
}

step_link() {
  step "Link configs"
  local C="$L/config"
  link_common "$HOME/.config/espanso"
  link "$C/fish/config.fish"            "$HOME/.config/fish/config.fish"
  for f in "$C"/fish/functions/*.fish; do link "$f" "$HOME/.config/fish/functions/$(basename "$f")"; done
  link "$C/alacritty/alacritty.toml"    "$HOME/.config/alacritty/alacritty.toml"
  [ -f "$HOME/.config/alacritty/catppuccin-macchiato.toml" ] || \
    run curl -fsSL -o "$HOME/.config/alacritty/catppuccin-macchiato.toml" https://github.com/catppuccin/alacritty/raw/main/catppuccin-macchiato.toml
  link "$C/bottom/bottom.toml"          "$HOME/.config/bottom/bottom.toml"
  link "$C/touchegg/touchegg.conf"      "$HOME/.config/touchegg/touchegg.conf"
  link "$C/code/settings.json"          "$HOME/.config/Code/User/settings.json"
  link "$C/code/keybindings.json"       "$HOME/.config/Code/User/keybindings.json"
  if has code; then
    while read -r ext; do run code --install-extension "$ext" --force >/dev/null; done < <(list "$C/code/extensions.txt")
    ok "VS Code extensions"
  fi
  run mkdir -p "$HOME/.config/autostart"
  run cp "$C/autostart/"*.desktop "$HOME/.config/autostart/"
  # Block Firefoo's license/update servers (see linux/config/hosts)
  if ! grep -q 'firefoo.app' /etc/hosts; then run sh -c "cat '$C/hosts' | $SUDO tee -a /etc/hosts >/dev/null"; ok "/etc/hosts"; fi
  # Hide default XDG folders from the Nautilus sidebar
  [ -f "$HOME/.config/user-dirs.conf" ] || run sh -c "echo 'enabled=false' > '$HOME/.config/user-dirs.conf'"
}

step_shell() {
  step "fish"
  local fish; fish="$(command -v fish || true)"
  [ -n "$fish" ] || { warn "fish missing (packages step)"; return; }
  if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$fish" ]; then
    run sudo chsh -s "$fish" "$USER" || warn "could not change shell, run: chsh -s $fish"
  fi
  ok "default shell: $fish"
  run fish -c 'type -q fisher; or begin; curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source; and fisher install jorgebucaran/fisher; end'
  run fish -c 'fisher install lgathy/google-cloud-sdk-fish-completion' || warn "fisher plugins failed"
  local d="$HOME/.config/fish/completions" c
  run mkdir -p "$d"
  while read -r c; do
    [ -f "$d/$c.fish" ] || run curl -fsSL -o "$d/$c.fish" "https://raw.githubusercontent.com/fish-shell/fish-shell/master/share/completions/$c.fish" \
      || { rm -f "$d/$c.fish"; warn "no upstream completion for $c"; }
  done < <(list "$L/packages/fish-completions.txt")
  has fnm  && run sh -c "fnm completions --shell fish > '$d/fnm.fish'"
  has pnpm && run sh -c "pnpm completion fish > '$d/pnpm.fish'"
  ok "completions"
}

step_gnome()   { step "GNOME"; run bash "$L/gnome.sh"; }
step_secrets() { step "Secrets"; setup_secrets; }
step_private() { step "Private config"; restore_private; }

main_steps "repos packages apps node link shell gnome secrets private" "$@"
echo "Manual steps left: see linux/README.md (Bitwarden, browser extensions, Mega, NextDNS, powertop)."
