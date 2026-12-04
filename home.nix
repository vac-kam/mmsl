{ config, lib, pkgs, ... }:

let
  host = import ./host.nix;

  blackWallpaper = pkgs.runCommand "black-wallpaper.png" {
    nativeBuildInputs = [ pkgs.imagemagick ];
  } ''
    magick -size 1x1 xc:black PNG32:$out
  '';

  linkDots = dir: mkSource:
    builtins.mapAttrs (name: _: mkSource name) (removeAttrs (builtins.readDir dir) [ ".gitkeep" ]);
in
{
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    historySubstringSearch.enable = true;
    history = {
      size = 100000;
      save = 100000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };
    shellAliases = {
      lg = "lazygit";
      vim = "nvim";
      rebuild = "${host.homeDirectory}/.config/mmsl/build.sh";
      nixclean = "sudo nix-collect-garbage --delete-older-than 7d && nix-collect-garbage --delete-older-than 7d";
    };
    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];
    initContent = lib.mkMerge [
      (lib.mkBefore ''
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''
        [[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh
      ''
    ];
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.git = {
    enable = true;
    settings.user = {
      name = host.gitName;
      email = host.gitEmail;
    };
  };

  programs.desktoppr = {
    enable = true;
    settings = {
      picture = "${blackWallpaper}";
      color = "000000";
      scale = "fill";
    };
  };

  # Every entry in dots/config/ is symlinked out of store into ~/.config/, so edits apply live.
  xdg.configFile = linkDots ./dots/config (name: {
    source = config.lib.file.mkOutOfStoreSymlink "${host.homeDirectory}/.config/mmsl/dots/config/${name}";
  });

  # Every entry in dots/home/ is copied into ~/ via the store, so edits require a rebuild.
  home.file = linkDots ./dots/home (name: {
    source = ./dots/home/${name};
    recursive = true;
  });
}
