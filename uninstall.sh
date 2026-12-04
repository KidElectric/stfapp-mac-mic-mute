#!/bin/bash
# Remove the LaunchAgent and installed app.
LABEL=local.micmute
pkill -x MicMute 2>/dev/null || true
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/MicMute.app"
echo "Uninstalled."
