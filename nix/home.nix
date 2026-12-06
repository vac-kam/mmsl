{
  config,
  lib,
  pkgs,
  ...
}:

let
  host = import ./host.nix;

  linkDots =
    dir: mkSource:
    builtins.mapAttrs (name: _: mkSource name) (removeAttrs (builtins.readDir dir) [ ".gitkeep" ]);
in
{
  # Optional, gitignored commit signing settings (see commit-signing.nix.example)
  imports = if builtins.pathExists ./commit-signing.nix then [ ./commit-signing.nix ] else [ ];

  home.stateVersion = "26.11";

  home.sessionVariables.EDITOR = "nvim";

  programs.home-manager.enable = true;

  # XDG_CONFIG_HOME=~/.config, so CLI tools (e.g. lazygit) use ~/.config instead of ~/Library
  xdg.enable = true;

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    historySubstringSearch.enable = true;
    history = {
      path = "${config.home.homeDirectory}/.zsh_history"; # xdg.enable would move it into ~/.config/zsh
      size = 100000;
      save = 100000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };
    shellAliases = {
      lg = "lazygit";
      top = "btop";
      vim = "nvim";
      nixrebuild = "${host.homeDirectory}/.config/mmsl/build.sh";
      nixupdate = "nix flake update --flake ${host.homeDirectory}/.config/mmsl";
      nixclean = "sudo nix-collect-garbage --delete-older-than 7d && nix-collect-garbage --delete-older-than 7d";
    };
  };

  # Prompt, configured in dots/config/starship.toml
  programs.starship.enable = true;

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = host.gitName;
        email = host.gitEmail;
      };
      init.defaultBranch = "main";
    };
  };

  # delta as git's pager (git diff/show/log -p, git add -p)
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true; # n/N jump between files
      syntax-theme = "ansi"; # terminal palette colors
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Lets `npm i -g` install into the home directory instead of the read-only nix store
  home.sessionVariables.NPM_CONFIG_PREFIX = "$HOME/.npm-global";
  home.sessionPath = [ "$HOME/.npm-global/bin" ];

  # Every entry in dots/config/ is symlinked out of store into ~/.config/, so edits apply live.
  xdg.configFile = linkDots ../dots/config (name: {
    source = config.lib.file.mkOutOfStoreSymlink "${host.homeDirectory}/.config/mmsl/dots/config/${name}";
  });

  # Every entry in dots/home/ is copied into ~/ via the store, so edits require a rebuild.
  home.file = linkDots ../dots/home (name: {
    source = ../dots/home/${name};
    recursive = true;
  });
}
