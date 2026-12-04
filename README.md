# Make Mac Suck Less
Opinionated declarative MacOS setup, leveraging nix-darwin where possible, otherwise settling for mise and other declaratively driven options.

## Architecture
- `build.sh` - Wrap nix rebuild with other declarativity related stuff, such as generating host.nix, ensuring macos state/dependencies nix-darwin doesn't control, etc.
- `*.nix` - Nix configuration.
- `dots/config/` - dotfiles symlinked into `~/.config/` leveraging home-manager (TO BE IMPLEMENTED!)
- `dots/home/` - dotfiles symlinked into `~/` leveraging home-manager (only `~/.config/` symlinks support mutability, hence `~/` lives separately) (TO BE IMPLEMENTED!)
