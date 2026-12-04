#!/bin/bash
# Build MicMute, install to ~/Applications, and register a LaunchAgent so it starts at login.
set -e
cd "$(dirname "$0")"
LABEL=local.micmute
DEST="$HOME/Applications/MicMute.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

./build.sh
pkill -x MicMute 2>/dev/null || true
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$DEST"
cp -R MicMute.app "$DEST"

cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array>
  <string>/usr/bin/open</string><string>-a</string><string>$DEST</string>
</array>
<key>RunAtLoad</key><true/>
</dict></plist>
PL

launchctl bootstrap "gui/$(id -u)" "$PLIST"
open -a "$DEST"
echo "Installed to $DEST; will launch at login."
echo "Grant Accessibility + Input Monitoring to this copy if prompted (path changed)."
