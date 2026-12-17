# dotfiles

My machine setup, for **macOS** (Apple Silicon, zsh) and **Linux** (Pop!_OS / Ubuntu 24.04, fish).
One command installs everything; one command saves the current settings back here.

## New machine

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/FPierre/dotfiles/main/install.sh)
```

It clones this repo to `~/dotfiles` and runs the installer for the current OS.
On macOS, sign in to the App Store first (for App Store apps). If the Xcode
Command Line Tools are missing, it starts their install: run the command again
when it's done.

Already cloned:

```bash
./install.sh              # everything (safe to re-run, skips what's done)
./install.sh --help       # list the steps
./install.sh link prefs   # only some steps
DRY_RUN=1 ./install.sh    # show what would change, change nothing
```

Existing files are never overwritten: they are moved to `~/.dotfiles-backup/<date>/`
before a symlink takes their place.

## Before wiping a machine / after changing settings

```bash
./backup.sh               # export app prefs, Claude settings, package inventories
./backup.sh private       # + SSH, GPG, kube, ~/.secrets, ~/.npmrc into config/private/
git add -A && git commit -m "update settings"
```

Most configs are symlinks into this repo, so edits are already here; `backup.sh`
covers what can't be a symlink and lists installed apps missing from the
package lists. `config/private/` is git-ignored: copy it to an encrypted backup,
and put it back in the repo folder before `./install.sh private` on the new machine.

## Layout

| Folder    | What                                                                          |
| --------- | ----------------------------------------------------------------------------- |
| `common/` | Shared by both OSes: git, starship, espanso snippets, Claude Code settings    |
| `macos/`  | `Brewfile`, zsh, Warp, iTerm2, Raycast, Rectangle, BetterDisplay, `defaults.sh`, `dock.sh` → [macos/README.md](macos/README.md) |
| `linux/`  | Package lists, fish, Alacritty, VS Code, GNOME (`gnome.sh`), touchegg → [linux/README.md](linux/README.md) |
| `lib/`    | Shell helpers used by the scripts                                             |

## Secrets

Tokens (`GITHUB_TOKEN`, `TIPTAP_PRO_TOKEN`, ...) live in `~/.secrets`, created
from [`secrets.env.example`](secrets.env.example) by the installer and loaded by
zsh (`~/.zshenv`) and fish. Never commit it.

Machine-only settings stay out of git too: `~/.zshrc.local` (zsh) and
`~/.gitconfig.local` (git) are loaded when present, e.g. for work scripts or a
work git identity.

## Claude Code and Orca

- **Claude Code** is installed with its native installer (auto-updates) on both OSes.
  `common/claude/` holds the theme, model and keybinding settings; they are
  merged into `~/.claude/` rather than symlinked, because Orca adds its own
  hooks to that file.
- **Orca** is installed from its GitHub releases (`.dmg` on macOS, `.deb` on
  Linux) and updates itself. Its settings sync with the Orca account.
