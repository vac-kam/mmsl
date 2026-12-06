# Make Mac Suck Less

Declarative macOS via nix-darwin + home-manager.

> [!WARNING]
> Fresh / factory-reset Macs only. Will clash with an existing setup.

```sh
curl -fsSL https://raw.githubusercontent.com/vac-kam/mmsl/HEAD/install.sh | sh
```

Then `rebuild` to apply changes.

## Features

- AeroSpace tiling, JankyBorders glow, Raycast
- Ghostty + tmux + nvim + zsh/starship, all on one palette
- Light/dark-aware wallpaper and borders (`ctrl-alt-p` toggles)
- Touch ID sudo (works in tmux), Fn/Ctrl swapped on the built-in keyboard
- Live-editable dotfiles

## Layout

| Path           |                                                                       |
| -------------- | --------------------------------------------------------------------- |
| `install.sh`   | clone + `build.sh`                                                    |
| `build.sh`     | installs Nix / CLT / Rosetta, generates `nix/host.nix`, rebuilds      |
| `nix/`         | system (`configuration.nix`), user (`home.nix`), `appearance.nix`     |
| `dots/config/` | → `~/.config/`, live symlinks                                         |
| `dots/home/`   | → `~/`, needs `rebuild`                                               |
| `wallpaper*`   | optional, gitignored: `wallpaper-{dark,light}.*` or one `wallpaper.*` |

## Notes

- New top-level entries in `dots/*/` need a `rebuild`.
- Hostname comes from macOS, so change it there.
