#!/usr/bin/env bash
#
# macOS native settings via the CLI.
#
# macOS stores almost every preference in .plist files. The native way to read
# and write them from the terminal is the `defaults` command — it edits the very
# same files the System Settings GUI does. Other native helpers are used below
# for things `defaults` can't reach (hostname, power, App Store apps).
#
# Inspect before you change:
#   defaults read com.apple.dock                 # dump a whole domain
#   defaults read com.apple.dock autohide        # one key
#   defaults domains | tr ',' '\n'               # list every domain
#   defaults read-type com.apple.dock autohide   # see the value type (bool/int/...)
# Revert a key:
#   defaults delete com.apple.dock autohide
#
# Run with:  ./install.sh macos   (or: bash macos/defaults.sh)
# Re-runnable (idempotent). Tested on macOS 26 (Tahoe), Apple Silicon.

set -euo pipefail

echo "Applying macOS defaults… (you may be asked for your password)"

# Close System Settings so it doesn't overwrite changes we're about to make.
osascript -e 'tell application "System Settings" to quit' 2>/dev/null || true

###############################################################################
# Keyboard & input
###############################################################################
# Key repeat rate + delay until repeat (lower = faster).
defaults write -g KeyRepeat -int 5
defaults write -g InitialKeyRepeat -int 25
# Disable press-and-hold accent popup so key repeat works everywhere.
defaults write -g ApplePressAndHoldEnabled -bool false
# Use F1, F2, … as standard function keys (hold Fn for brightness/volume/etc).
defaults write -g com.apple.keyboard.fnState -bool true
# Press the Fn / 🌐 key to show the Emoji & Symbols picker.
# 0=do nothing, 1=change input source, 2=emoji & symbols, 3=dictation.
defaults write com.apple.HIToolbox AppleFnUsageType -int 2
# Disable "smart" substitutions that mangle code/quotes.
defaults write -g NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write -g NSAutomaticDashSubstitutionEnabled -bool false
defaults write -g NSAutomaticCapitalizationEnabled -bool false
defaults write -g NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write -g NSAutomaticSpellingCorrectionEnabled -bool false

###############################################################################
# Trackpad & gestures
###############################################################################
# Tap to click off.
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool false
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool false
# "Natural" scrolling on.
defaults write -g com.apple.swipescrolldirection -bool true

# Tracking speed. The slider has discrete steps:
#   0.0, 0.125, 0.5, 0.6875, 0.875, 1.0, 1.5, 2.0, 2.5, 3.0
# Max is 3.0, so "max minus one step" = 2.5.
defaults write -g com.apple.trackpad.scaling -float 2.5

# More Gestures — horizontal:
#   Swipe between pages          = 3 fingers (TrackpadThreeFingerHoriz: 0=off, 1=pages, 2=apps)
#   Swipe between full-screen apps = 4 fingers (TrackpadFourFingerHoriz:  0=off, 2=on)
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerHorizSwipeGesture -int 1
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerHorizSwipeGesture -int 1
defaults write com.apple.AppleMultitouchTrackpad TrackpadFourFingerHorizSwipeGesture -int 2
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadFourFingerHorizSwipeGesture -int 2

# More Gestures — vertical (Mission Control = swipe up, App Exposé = swipe down):
#   Use 4 fingers (=2) for the vertical gesture; 3-finger vertical is left at 1.
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerVertSwipeGesture -int 1
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerVertSwipeGesture -int 1
defaults write com.apple.AppleMultitouchTrackpad TrackpadFourFingerVertSwipeGesture -int 2
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadFourFingerVertSwipeGesture -int 2
# Mission Control on (swipe up), App Exposé off (swipe down), Show Desktop off.
defaults write com.apple.dock showMissionControlGestureEnabled -bool true
defaults write com.apple.dock showAppExposeGestureEnabled -bool false
defaults write com.apple.dock showDesktopGestureEnabled -bool false

# NOTE: three-finger drag is intentionally NOT enabled here. When it's on, macOS
# pushes page/Mission Control swipes onto four fingers, which would conflict with
# the 3-finger gestures above. Turn it on under System Settings > Accessibility
# only if you prefer it instead of these swipes.

###############################################################################
# Finder
###############################################################################
defaults write com.apple.finder AppleShowAllFiles -bool true          # show hidden files
defaults write -g AppleShowAllExtensions -bool true                   # show all extensions
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder FXDefaultSearchScope -string "SCev"   # search this Mac
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"   # list view
defaults write com.apple.finder _FXSortFoldersFirst -bool true
# Don't write .DS_Store on network/USB volumes.
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

###############################################################################
# Dock
###############################################################################
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock tilesize -int 46
defaults write com.apple.dock mru-spaces -bool false                  # don't reorder Spaces
defaults write com.apple.dock show-process-indicators -bool false     # "Show indicators for open applications" off
defaults write com.apple.dock show-recents -bool false                # "Show suggested and recent apps in Dock" off
# Dock apps and spacers are set by macos/dock.sh.

###############################################################################
# Keyboard shortcuts
###############################################################################
# Free Cmd+Space for Raycast: turn off the Spotlight shortcuts (64 = search,
# 65 = Finder search window). Raycast's own hotkey lives in its .rayconfig.
for id in 64 65; do
  /usr/libexec/PlistBuddy -c "Set :AppleSymbolicHotKeys:$id:enabled false" \
    "$HOME/Library/Preferences/com.apple.symbolichotkeys.plist" 2>/dev/null || true
done
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u 2>/dev/null || true

###############################################################################
# Siri
###############################################################################
# Disable "Ask Siri" and hide Siri from the menu bar. (Fully removing Siri's
# background processes would require disabling SIP, which we don't do.)
defaults write com.apple.assistant.support "Assistant Enabled" -bool false
defaults write com.apple.Siri StatusMenuVisible -bool false

###############################################################################
# Screenshots
###############################################################################
defaults write com.apple.screencapture location -string "$HOME/Downloads"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true

###############################################################################
# System
###############################################################################
# Save/print panels expanded by default.
defaults write -g NSNavPanelExpandedStateForSaveMode -bool true
defaults write -g PMPrintingExpandedStateForPrint -bool true
# Avoid creating .DS_Store-style hidden cruft you don't want — keep ASCII paths.

# Hostname (uncomment and set to taste — native, not `defaults`):
# sudo scutil --set ComputerName "pierre-mbp"
# sudo scutil --set HostName    "pierre-mbp"
# sudo scutil --set LocalHostName "pierre-mbp"

# Power (native `pmset`): never sleep display on AC, sleep on battery after 10m.
# sudo pmset -c displaysleep 0
# sudo pmset -b displaysleep 10

###############################################################################
# Restart affected apps so changes take effect immediately
###############################################################################
for app in Finder Dock SystemUIServer; do
  killall "$app" >/dev/null 2>&1 || true
done

echo "Done. Some changes need a logout/restart to fully apply."
