#!/bin/sh
set -eu

REPO="https://github.com/vac-kam/mmsl.git"
CONFIG_DIR="$HOME/.config/mmsl"

# git ships with the Xcode Command Line Tools
if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install
    echo "Finish installing the Xcode Command Line Tools, then run this installer again."
    exit 1
fi

if [ -d "$CONFIG_DIR/.git" ]; then
    echo "$CONFIG_DIR already exists, skipping clone."
else
    mkdir -p "$HOME/.config"
    git clone "$REPO" "$CONFIG_DIR"
fi

# stdin is the curl pipe, so hand build.sh the terminal for its prompts
exec "$CONFIG_DIR/build.sh" </dev/tty
