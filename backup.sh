#!/usr/bin/env bash
# Entry point: runs macos/backup.sh or linux/backup.sh. Pass step names to run
# only those, --help to list them, DRY_RUN=1 to preview.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

case "$(uname -s)" in
  Darwin) exec "$here/macos/backup.sh" "$@" ;;
  Linux)  exec "$here/linux/backup.sh" "$@" ;;
  *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac
