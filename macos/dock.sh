#!/usr/bin/env bash
# Rebuild the Dock: Finder | Settings | Brave, Slack | Chrome, Notion | Orca, Claude
# Re-runnable. Needs dockutil (in the Brewfile).
set -euo pipefail
command -v dockutil >/dev/null || { echo "dockutil missing: brew install dockutil" >&2; exit 1; }

apps=(
  "/System/Applications/System Settings.app"
  "|"
  "/Applications/Brave Browser.app"
  "/Applications/Slack.app"
  "|"
  "/Applications/Google Chrome.app"
  "/Applications/Notion.app"
  "|"
  "/Applications/Orca.app"
  "/Applications/Claude.app"
)

dockutil --remove all --no-restart >/dev/null
for app in "${apps[@]}"; do
  if [ "$app" = "|" ]; then
    dockutil --add '' --type small-spacer --section apps --no-restart >/dev/null
  elif [ -d "$app" ]; then
    dockutil --add "$app" --no-restart >/dev/null
  else
    echo "  ! not installed, left out of the Dock: $app" >&2
  fi
done
killall Dock
