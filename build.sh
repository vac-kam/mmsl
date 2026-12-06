#!/usr/bin/env bash
set -euo pipefail

CONFIG_DIR="$HOME/.config/mmsl"

# Generate machine-specific configuration
HOSTNAME="$(scutil --get LocalHostName)"
USERNAME="$(whoami)"
HOST_FILE="$CONFIG_DIR/nix/host.nix"

read_host_value() {
    [[ -f "$HOST_FILE" ]] || return 0
    sed -n "s/^[[:space:]]*$1 = \"\(.*\)\";[[:space:]]*$/\1/p" "$HOST_FILE" | sed 's/\\\(.\)/\1/g'
}

prompt_value() {
    local value=""
    while [[ -z "$value" ]]; do
        read -rp "$1: " value
    done
    printf '%s' "$value"
}

nix_escape() {
    printf '%s' "$1" | sed 's/[\\"$]/\\&/g'
}

GIT_NAME="$(read_host_value gitName)"
GIT_EMAIL="$(read_host_value gitEmail)"
[[ -n "$GIT_NAME" ]] || GIT_NAME="$(prompt_value "Git name")"
[[ -n "$GIT_EMAIL" ]] || GIT_EMAIL="$(prompt_value "Git email")"

cat > "$HOST_FILE" <<EOF
{
  hostname = "$HOSTNAME";
  username = "$USERNAME";
  homeDirectory = "/Users/$USERNAME";
  gitName = "$(nix_escape "$GIT_NAME")";
  gitEmail = "$(nix_escape "$GIT_EMAIL")";
}
EOF

HOST="$(scutil --get LocalHostName)"

# path: (not git) so the gitignored, generated host.nix is visible to the flake
FLAKE="path:$CONFIG_DIR#mmsl"

# Install Nix if missing
if ! command -v nix &>/dev/null; then
    curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh
fi

# Install Xcode Command Line Tools if missing
if ! xcode-select -p &>/dev/null; then
    echo "Xcode Command Line Tools missing. Installing..."
    xcode-select --install
    echo "Complete the installation, then run ./build.sh again."
    exit 1
fi

# Install Rosetta 2 (x86_64 app support) if missing
if ! arch -x86_64 /usr/bin/true &>/dev/null; then
    echo "Rosetta 2 missing. Installing..."
    sudo softwareupdate --install-rosetta --agree-to-license
fi

NIX_BIN="$(command -v nix || true)"
if [[ -z "$NIX_BIN" ]]; then
    NIX_BIN="/nix/var/nix/profiles/default/bin/nix"
fi

if [[ ! -x "$NIX_BIN" ]]; then
    echo "Error: Nix executable not found."
    exit 1
fi

# First activation: preserve the installer-generated Nix config
if [[ ! -x /run/current-system/sw/bin/darwin-rebuild ]]; then
    if [[ -f /etc/nix/nix.conf && ! -L /etc/nix/nix.conf ]]; then
        BACKUP="/etc/nix/nix.conf.before-nix-darwin"

        if [[ -e "$BACKUP" ]]; then
            echo "Error: Backup already exists. Inspect /etc/nix manually."
            exit 1
        fi

        sudo mv /etc/nix/nix.conf "$BACKUP"
    fi

    sudo env HOME=/var/root \
        "$NIX_BIN" --extra-experimental-features "nix-command flakes" \
        run nix-darwin -- switch --flake "$FLAKE"
else
    # Subsequent activations
    sudo env HOME=/var/root \
        PATH="/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
        /run/current-system/sw/bin/darwin-rebuild switch --flake "$FLAKE"
fi

# Apply changed user defaults (e.g. keyboard shortcuts) to the running session.
# nix-darwin does this as root, which doesn't reach the user's session.
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

# AeroSpace isn't restarted on rebuilds (that would collapse all workspaces), so reload its config
/run/current-system/sw/bin/aerospace reload-config 2>/dev/null || true

echo "Configuration activated successfully."

GH=/run/current-system/sw/bin/gh
if ! "$GH" auth status &>/dev/null; then
    "$GH" auth login
fi
