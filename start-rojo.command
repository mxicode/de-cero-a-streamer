#!/bin/bash
# Double-click this file on the Mac mini to start the Rojo server for De Cero a Streamer.
export PATH="$HOME/.aftman/bin:$HOME/.foreman/bin:$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
cd "$(dirname "$0")" || exit 1
if ! command -v rojo >/dev/null 2>&1; then
  echo "Rojo was not found on this Mac. Tell Claude: 'rojo not found'."
  read -n 1 -s -r -p "Press any key to close"
  exit 1
fi
echo "Starting Rojo... leave this window open. In Studio, press Connect on the Rojo prompt."
rojo serve
