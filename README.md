# Make Mac Suck Less
Opinionated declarative MacOS setup, leveraging nix-darwin where possible, otherwise settling for mise and other declaratively driven options.

## Architecture
- `build.sh` - Wrap nix rebuild with other declarativity related stuff, such as generating host.nix, ensuring macos state/dependencies nix-darwin doesn't control, etc.
- `*.nix` - Nix configuration.
- `dots/config/` - dotfiles symlinked into `~/.config/` leveraging home-manager. Symlinks point straight at this repo, so edits apply without a rebuild.
- `dots/home/` - dotfiles symlinked into `~/` leveraging home-manager. They go through the nix store, so they are read-only and edits require a rebuild.

New top-level entries in `dots/*/` require a rebuild and must be tracked by git (at least `git add`), otherwise the flake doesn't see them.
