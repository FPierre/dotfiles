#!/usr/bin/env bash
# GNOME / Pop!_OS settings and shortcuts. Re-runnable.
set -euo pipefail
command -v gsettings >/dev/null || { echo "gsettings not found (not a GNOME session?)" >&2; exit 1; }
gs() { gsettings set "$@" || echo "  ! failed: gsettings set $*" >&2; }

# Alt+Tab: switch windows (not apps), current workspace only, ungrouped
gs org.gnome.desktop.wm.keybindings switch-applications "[]"
gs org.gnome.desktop.wm.keybindings switch-windows "['<Alt>Tab']"
gs org.gnome.shell.app-switcher current-workspace-only true

# Interface
gs org.gnome.desktop.interface clock-show-weekday true
gs org.gnome.desktop.interface document-font-name 'Roboto Slab 13'
gs org.gnome.desktop.interface enable-animations false
gs org.gnome.desktop.interface font-name 'DejaVu Sans 12'
gs org.gnome.desktop.interface gtk-theme 'Pop-dark'
gs org.gnome.desktop.interface monospace-font-name 'Fira Mono 13'
gs org.gnome.desktop.interface show-battery-percentage true
gs org.gnome.desktop.calendar show-weekdate true
gs org.gnome.desktop.privacy remember-recent-files false
gs org.gnome.desktop.search-providers disabled "['org.gnome.Contacts.desktop', 'org.gnome.Calculator.desktop', 'org.gnome.Calendar.desktop', 'org.gnome.seahorse.Application.desktop', 'org.gnome.Terminal.desktop']"

# Workspaces: Ctrl+Alt+arrows to switch, Ctrl+Super+arrows to move a window
gs org.gnome.desktop.wm.keybindings move-to-workspace-down "['<Primary><Super>Down']"
gs org.gnome.desktop.wm.keybindings move-to-workspace-left "['<Primary><Super>Left']"
gs org.gnome.desktop.wm.keybindings move-to-workspace-right "['<Primary><Super>Right']"
gs org.gnome.desktop.wm.keybindings move-to-workspace-up "['<Primary><Super>Up']"
gs org.gnome.desktop.wm.keybindings switch-to-workspace-down "['<Primary><Alt>Down']"
gs org.gnome.desktop.wm.keybindings switch-to-workspace-left "['<Control><Alt>Left']"
gs org.gnome.desktop.wm.keybindings switch-to-workspace-right "['<Control><Alt>Right']"
gs org.gnome.desktop.wm.keybindings switch-to-workspace-up "['<Control><Alt>Up']"
gs org.gnome.desktop.wm.keybindings toggle-maximized "['<Alt>apostrophe']"
# Free Ctrl+Super+Left/Right (they clash with "move to workspace")
gs org.gnome.desktop.wm.keybindings move-to-monitor-left "@as []"
gs org.gnome.desktop.wm.keybindings move-to-monitor-right "@as []"

# Launchers: Ctrl+Alt+Z files, +T terminal, +E browser, +R IDE
gs org.gnome.settings-daemon.plugins.media-keys home "['<Primary><Alt>z']"
gs org.gnome.settings-daemon.plugins.media-keys terminal "['<Primary><Alt>t']"
gs org.gnome.settings-daemon.plugins.media-keys www "['<Primary><Alt>e']"
K=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/
gs org.gnome.settings-daemon.plugins.media-keys custom-keybindings "['$K']"
gs "org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$K" name 'Code'
gs "org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$K" command '/usr/bin/code'
gs "org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$K" binding '<Primary><Alt>r'

# Windows
gs org.gnome.mutter attach-modal-dialogs false
gs org.gnome.mutter center-new-windows true
gs org.gnome.mutter dynamic-workspaces false

echo "GNOME settings applied."
