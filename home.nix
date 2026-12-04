{ pkgs, ... }:

let
  blackWallpaper = pkgs.runCommand "black-wallpaper.png" {
    nativeBuildInputs = [ pkgs.imagemagick ];
  } ''
    magick -size 1x1 xc:black PNG32:$out
  '';
in
{
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;
  programs.zsh.enable = true;

  programs.desktoppr = {
    enable = true;
    settings = {
      picture = "${blackWallpaper}";
      color = "000000";
      scale = "fill";
    };
  };
}
