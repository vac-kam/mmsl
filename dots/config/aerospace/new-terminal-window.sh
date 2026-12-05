#!/bin/bash
# Always a new window, unlike Spotlight/Dock, which only focus a running app
if pgrep -xq ghostty; then
    osascript -e 'tell application id "com.mitchellh.ghostty"' -e 'new window' -e 'activate' -e 'end tell'
else
    open -b com.mitchellh.ghostty
fi
