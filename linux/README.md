# Linux

Pop!_OS / Ubuntu 24.04, amd64, fish. Run `./install.sh` from the repo root.

> Needed: phone with 2FA, Bitwarden master password, SSH/GPG backup (`config/private/`)

## What gets set up

`./install.sh` (see `./install.sh --help`):

- apt sources (fish, Alacritty, git, GitHub CLI, Brave, VS Code, TablePlus) and
  packages from [`packages/apt.txt`](packages/apt.txt)
- Flatpak apps from [`packages/flatpak.txt`](packages/flatpak.txt)
- Orca (`.deb`), Claude Code, Espanso, bottom (`btm`), Starship
- fnm + Node LTS + yarn/pnpm + global CLIs from [`packages/node-globals.txt`](packages/node-globals.txt)
- symlinks: fish, Alacritty (+ Catppuccin theme), bottom, touchegg, VS Code
  settings and extensions, plus the shared git/starship/espanso/Claude configs
- fish as default shell, fisher, gcloud completion, completions from
  [`packages/fish-completions.txt`](packages/fish-completions.txt)
- GNOME settings and shortcuts: [`gnome.sh`](gnome.sh)
- `/etc/hosts` entries from `config/hosts`, autostart entries, Nautilus sidebar

`./backup.sh` dumps dconf, the VS Code extension list and Claude settings, and
lists apt/Flatpak packages installed by hand but missing from `packages/`.

## Manual steps

- Bitwarden: install the browser extension and sign in
- [GNOME Shell extensions](https://extensions.gnome.org/)
- `sudo powertop` to tune power usage
- [NextDNS](https://nextdns.io/)
- Espanso emoji package: `espanso install actually-all-emojis`

### Touchpad configuration

![Screenshot from 2023-01-27 08-17-10](https://user-images.githubusercontent.com/3307327/215030385-267e9a6d-6391-4bba-bb9c-180754bece9e.png)

### Browser configuration

- Install [Shortkeys](https://chrome.google.com/webstore/detail/shortkeys-custom-keyboard/logpjaacgmcbpdkdchjiaagddngobkck/reviews?hl=en-US&gl=US) extension with the following configuration:

```json
[
  {
    "key": "ctrl+up",
    "label": "Tab left",
    "action": "prevtab",
    "sites": "",
    "sitesArray": [""],
    "activeInInputs": true,
    "blacklist": false
  },
  {
    "key": "ctrl+down",
    "label": "Tab right",
    "action": "nexttab",
    "sites": "",
    "sitesArray": [""],
    "activeInInputs": true,
    "blacklist": false
  },
  {
    "key": "ctrl+shift+up",
    "label": "Move tab to left",
    "action": "movetableft",
    "sites": "",
    "sitesArray": [""],
    "activeInInputs": true,
    "blacklist": false
  },
  {
    "key": "ctrl+shift+down",
    "label": "Move tab to right",
    "action": "movetabright",
    "sites": "",
    "sitesArray": [""],
    "activeInInputs": true,
    "blacklist": false
  }
]
```

### Mega.nz

[App](https://mega.io/desktop)

Sync configuration:

|   Local   |   Mega    |
| :-------: | :-------: |
| Documents | Documents |

```
*.crdownload
*.lock
*.log
*.sb-????????-??????
*.tmp
*~.*
.
..
.git
Thumbs.db
desktop.ini
dist
node_modules
~*
```

### Other tools

#### [Google Cloud CLI](https://cloud.google.com/sdk/docs/install#deb)

#### [Cloud SQL Proxy](https://github.com/GoogleCloudPlatform/cloud-sql-proxy#installation)

#### [Firefoo](https://github.com/mltek/firefoo-releases/releases)

#### PostgreSQL server: via Docker (over `apt`)

#### [PostgreSQL client](https://www.postgresql.org/download/linux/ubuntu/)

```sh
sudo sh -c 'echo "deb http://apt.postgresql.org/pub/repos/apt '(lsb_release -cs)'-pgdg main" > /etc/apt/sources.list.d/pgdg.list' \
  wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | sudo apt-key add -
```

## Backup checklist (besides `./backup.sh`)

- `~/.firefoo/saved-queries/`, `~/.tableplus/queries/`, `~/.tableplus/settings/connections.json`
- `~/Downloads/`, `~/Pictures/`, `~/Screenshots/`, `~/Videos/`
- `~/Workspace/` without `node_modules/`:

  ```sh
  rsync -rv ~/Workspace /media/pierre/SanDisk\ 256Go/Backup \
    --exclude=node_modules --exclude=env --exclude=.cache --exclude=dist
  ```

- GPG keys, if not using `./backup.sh private` ([source](https://serverfault.com/a/1040984)):

  ```sh
  gpg --export --armor "<your-key-id>" > gpg.pub.asc
  gpg --export-secret-keys --armor "<your-key-id>" > gpg.priv.asc
  gpg --export-secret-subkeys --armor "<your-key-id>" > gpg.sub_priv.asc
  gpg --export-ownertrust > ownertrust.txt
  ```

## Behaviors

### Touchpad

The touchpad should:

- Go back: 3 fingers swipe on left
- Go next: 3 fingers swipe on right

### OS

- Navigate through workspaces: `ctrl` + `alt` + `key up|right|down|left`
- Move window through workspaces: `ctrl` + `super` + `key up|right|down|left`
- Open universal search: `super`
- Open file browser: `ctrl` + `alt` + `z`
- Open browser: `ctrl` + `alt` + `e`
- Open IDE: `ctrl` + `alt` + `r`
- Open terminal: `ctrl` + `alt` + `t`
- Navigate on open windows on the same workspace: `alt` + `tab`

### Browser

- Open a new tab: `ctrl` + `t`
- Close a tab: `ctrl` + `w`
- Reload a tab: `ctrl` + `r`
- Move a tab: `ctrl` + `shift` + `key up|down`
- Navigate on tabs: `ctrl` + `key up|down`

### Code

- Move a line: `alt` + `key up|down`
- Duplicate a line: `ctrl` + `shift` + `alt` + `key up|down`

## Known issues

### Screen flicker on battery

```sh
sudo nano /boot/efi/loader/entries/Pop_OS-current.conf
```

Append `i915.enable_psr=0` to the `options root=UUID...` line. It should looks like:

```sh
options root=UUID=<your-root-uuid> ro quiet loglevel=0 systemd.show_status=false splash i915.enable_psr=0
```

```sh
sudo bootctl update
```

Then reboot

Sources:

- https://www.dell.com/community/Linux-General/XPS-13-7390-Ubuntu-Screen-flickering/td-p/7430121/page/3
- https://wiki.archlinux.org/title/Dell_XPS_13_(9310)#Random_Hangs_on_i915
- https://gitlab.com/risingprismtv/single-gpu-passthrough/-/wikis/2)-Editing-GRUB

## Hardware

### Thinkpad T14 Gen 5 AMD

Special keys:

- `Enter`: boot menu

### Dell XPS 13 9315

Special keys:

- `F2`: BIOS
- `F12`: boot menu

Boot on the bootable USB:

1. Disable UEFI in the BIOS
2. Go to boot menu
3. Select UEFI Mass Storage XXX 2 (USB icon)

### Pop!_OS installation issue

After the USB boot, the installation process may fail.
It is still possible to download again the OS image and copy to another USB key from the running virtual OS.
It seems the Corsair USB key works in any situation.
