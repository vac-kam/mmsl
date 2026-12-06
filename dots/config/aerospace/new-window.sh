#!/bin/bash
# Usage: new-window.sh <app-bundle-id> <command...>
# Runs the command (which opens a new window of the app) and makes sure that window ends up
# on the current workspace. Otherwise macOS activates the already running app, and AeroSpace
# follows it to the workspace of one of its existing windows.
aerospace=/run/current-system/sw/bin/aerospace
bundle=$1
shift

windows() { "$aerospace" list-windows --monitor all --app-bundle-id "$bundle" --format '%{window-id}'; }

workspace=$("$aerospace" list-workspaces --focused)
before=$(windows)

"$@" &

for _ in {1..50}; do
    sleep 0.1
    new=$(comm -13 <(sort <<<"$before") <(windows | sort) | head -1)
    [[ -n $new ]] && break
done
[[ -n $new ]] || exit 0

"$aerospace" move-node-to-workspace --window-id "$new" "$workspace" >/dev/null
"$aerospace" workspace "$workspace" >/dev/null
"$aerospace" focus --window-id "$new"
