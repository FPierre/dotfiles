# macOS

Tested on **macOS 26 (Tahoe)**, Apple Silicon, zsh. Run `./install.sh` from the repo root.

## What gets set up

| App / tool        | How                                                                 |
| ----------------- | ------------------------------------------------------------------- |
| Apps & CLIs       | [`Brewfile`](Brewfile) (Homebrew + App Store via `mas`)             |
| Orca              | latest GitHub release `.dmg`, then self-updating                    |
| Claude Code       | native installer; settings merged from `common/claude/`             |
| zsh               | `config/zsh/` → `~/.zshrc`, `~/.zprofile`, `~/.zshenv` (symlinks)   |
| Git, Starship     | `common/` (symlinks)                                                |
| Espanso           | `common/espanso/` → `~/Library/Application Support/espanso/`        |
| Warp              | `config/warp/settings.toml` + themes (symlinks); default terminal via `duti` |
| iTerm2            | `config/iterm2/` plist import                                       |
| Rectangle         | `config/rectangle/` plist import                                    |
| BetterDisplay     | `config/betterdisplay/` plist import (activate the Pro license after) |
| Raycast           | script commands symlinked to `~/Raycast scripts`; full settings in `raycast.rayconfig` (password-protected, import by hand) |
| Node.js           | Volta (`volta install node pnpm`)                                   |
| macOS settings    | [`defaults.sh`](defaults.sh)                                        |
| Dock              | [`dock.sh`](dock.sh) (dockutil)                                     |
| Account-synced    | Claude desktop, Brave, Chrome, Slack, Notion, 1Password, TablePlus, Orca |

Not automated: Jellyfin (iPad App Store app), DNS Easy Switcher and Story Studio
(no Homebrew cask), and work-managed apps (Falcon, Kandji Self Service).

## Behaviors

### Trackpad & keyboard

- 2 fingers up/down: natural scrolling
- 4 fingers up: Mission Control
- 3 fingers left/right: previous/next page
- 4 fingers left/right: switch Spaces
- F1, F2…: standard function keys
- `Option` + arrow: move the cursor word by word
- 🌐 key: emoji picker
- `Cmd` + `'`: maximize / restore window (Rectangle)

### Apps

- `Cmd` + `Space`: Raycast (Spotlight shortcut turned off)
- Finder, browser, Claude and terminal on hotkeys: Raycast
- `Option` `Option`: Claude quick entry
- `z <folder>`: jump to a folder in the terminal (zoxide)
- Search "Menu bar" in System Settings to customize it

### Dock

- No dot under open apps, no recent apps, auto-hide
- Finder, System Settings | Brave, Slack | Chrome, Notion | Orca, Claude

### External screen

- Built-in screen turned off when a display is connected (BetterDisplay Pro)

## Notes

- **Volta**: after install, `volta install node@22` etc. for other versions.
- **Raycast**: re-export over `config/raycast/raycast.rayconfig` (Settings > Advanced > Export) to update it.
- **BetterDisplay**: quit it before importing, the import overwrites its settings.
- `defaults.sh` is plain `defaults write` commands with comments: read it to see or tweak what changes.
