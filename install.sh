#!/usr/bin/env bash
# Entry point: runs macos/install.sh or linux/install.sh. Pass step names to run
# only those, --help to list them, DRY_RUN=1 to preview.
#
# Fresh machine, nothing cloned yet:
#   bash <(curl -fsSL https://raw.githubusercontent.com/FPierre/dotfiles/main/install.sh)
set -euo pipefail

REPO="https://github.com/FPierre/dotfiles.git"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"

if [ ! -f "$here/lib/common.sh" ]; then
  # Running from curl: clone first (git comes with the Xcode tools on macOS).
  target="${DOTFILES:-$HOME/dotfiles}"
  if [ "$(uname -s)" = Darwin ] && ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install || true
    echo "Finish the Xcode Command Line Tools install, then run this command again."; exit 0
  fi
  command -v git >/dev/null || { sudo apt-get update -q && sudo apt-get install -y -q git; }
  [ -d "$target/.git" ] || git clone "$REPO" "$target"
  exec "$target/install.sh" "$@"
fi

case "$(uname -s)" in
  Darwin) exec "$here/macos/install.sh" "$@" ;;
  Linux)  exec "$here/linux/install.sh" "$@" ;;
  *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac
