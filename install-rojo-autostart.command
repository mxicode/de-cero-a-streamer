#!/bin/bash
# Double-click ONCE on the Mac mini: makes Rojo start by itself every time you log in, and restart if it stops.
export PATH="$HOME/.aftman/bin:$HOME/.foreman/bin:$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
DIR="$(cd "$(dirname "$0")" && pwd)"
ROJO="$(command -v rojo)"
if [ -z "$ROJO" ]; then echo "Rojo was not found. Tell Claude: 'rojo not found'."; read -n 1 -s -r -p "Press any key"; exit 1; fi
PLIST="$HOME/Library/LaunchAgents/com.decero.rojo.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.decero.rojo</string>
<key>ProgramArguments</key><array><string>$ROJO</string><string>serve</string></array>
<key>WorkingDirectory</key><string>$DIR</string>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>StandardOutPath</key><string>/tmp/rojo.log</string>
<key>StandardErrorPath</key><string>/tmp/rojo.log</string>
</dict></plist>
PL
launchctl unload "$PLIST" 2>/dev/null
launchctl load "$PLIST"
echo "Done. Rojo now starts automatically and restarts if it stops."
read -n 1 -s -r -p "Press any key to close"
