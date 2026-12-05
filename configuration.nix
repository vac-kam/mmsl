{ config, lib, pkgs, ... }:

let
  host = import ./host.nix;
  appearanceSettings = import ./appearance.nix;

  # "#RRGGBB" or "#RRGGBBAA" -> JankyBorders' "glow(0xAARRGGBB)"
  borderGlow = hex:
    let
      rgb = builtins.substring 1 6 hex;
      alpha = if builtins.stringLength hex == 9 then builtins.substring 7 2 hex else "ff";
    in
    "glow(0x${alpha}${rgb})";

  filterNulls = v:
    if builtins.isAttrs v then lib.mapAttrs (_: filterNulls) (lib.filterAttrs (_: x: x != null) v)
    else if builtins.isList v then map filterNulls (lib.filter (x: x != null) v)
    else v;

  # Always a new window, unlike Spotlight/Dock, which only focus a running app
  newTerminalWindow = pkgs.writeShellScript "new-terminal-window" ''
    if pgrep -xq ghostty; then
      osascript -e 'tell application id "com.mitchellh.ghostty"' -e 'new window' -e 'activate' -e 'end tell'
    else
      open -b com.mitchellh.ghostty
    fi
  '';

  newFinderWindow = pkgs.writeShellScript "new-finder-window" ''
    osascript -e 'tell application "Finder"' -e 'make new Finder window to home' -e 'activate' -e 'end tell'
  '';

  # Wallpapers come from gitignored files in the repo root, per mode:
  #   wallpaper-{dark,light}.*  used as is
  #   wallpaper.*               used for both, darkened (dark) or lightened (light) by an overlay
  #                             whose strength is set in appearance.nix
  #   neither                   solid #000000 (dark) or #FFFFFF (light)
  findImage = base:
    let
      matches = builtins.filter (name: builtins.match "${base}\\.[^.]+" name != null)
        (builtins.attrNames (builtins.readDir ./.));
    in
    if matches == [ ] then null else ./. + "/${builtins.head matches}";

  mkWallpaper = mode: color:
    let
      overlayAlpha = toString (appearanceSettings.wallpaperOverlay.${mode} / 100.0);
      own = findImage "wallpaper-${mode}";
      base = findImage "wallpaper";
      magick = args: pkgs.runCommand "wallpaper-${mode}.png" {
        nativeBuildInputs = [ pkgs.imagemagick ];
      } "magick ${args} PNG32:$out";
    in
    if own != null then own
    else if base != null then
      magick "${base} \\( +clone -fill 'rgba(${color},${overlayAlpha})' -draw 'color 0,0 reset' \\) -composite"
    else
      magick "-size 1x1 xc:'rgb(${color})'";

  wallpaper = {
    dark = mkWallpaper "dark" "0,0,0";
    light = mkWallpaper "light" "255,255,255";
  };

  # Applies the light/dark variants of things that can't follow the system appearance on
  # their own. Run by dark-mode-notify at login and instantly on every light/dark switch.
  appearance = pkgs.writeShellScript "appearance" ''
    if [[ $DARKMODE == 1 ]]; then
      border="${borderGlow appearanceSettings.border.dark}" picture="${wallpaper.dark}"
    else
      border="${borderGlow appearanceSettings.border.light}" picture="${wallpaper.light}"
    fi

    # A running JankyBorders accepts new settings via `borders key=value`
    for _ in {1..50}; do
      pgrep -xq borders && break
      sleep 0.1
    done
    if pgrep -xq borders; then
      ${config.services.jankyborders.package}/bin/borders active_color="$border"
    fi

    ${pkgs.desktoppr}/bin/desktoppr all "$picture"
  '';

  builtinKeyboardMapping =
    let
      leftCtrl = 30064771296;
      fn = 1095216660483;
      mapping = builtins.toJSON {
        UserKeyMapping = [
          { HIDKeyboardModifierMappingSrc = leftCtrl; HIDKeyboardModifierMappingDst = fn; }
          { HIDKeyboardModifierMappingSrc = fn; HIDKeyboardModifierMappingDst = leftCtrl; }
        ];
      };
    in
    pkgs.writeShellScript "builtin-keyboard-mapping" ''
      /usr/bin/hidutil property --set '{"UserKeyMapping":[]}' >/dev/null
      /usr/bin/hidutil property --matching '{"Built-In":true}' --set '${mapping}' >/dev/null
    '';

  # Toggle light/dark with the same animated cross-fade as Control Center. System Events'
  # "set dark mode" switches instantly, without the transition. Uses private SkyLight/AppKit API.
  toggleAppearance = pkgs.writeText "toggle-appearance.js" ''
    ObjC.import("Cocoa");
    $.NSBundle.bundleWithPath("/System/Library/PrivateFrameworks/SkyLight.framework").load;
    ObjC.bindFunction("SLSGetAppearanceThemeLegacy", ["bool", []]);
    ObjC.bindFunction("SLSSetAppearanceThemeNotifying", ["void", ["bool", "bool"]]);

    $.SLSSetAppearanceThemeNotifying(!$.SLSGetAppearanceThemeLegacy(), false);
    $.NSClassFromString("NSGlobalPreferenceTransition").transition.postChangeNotificationCompletionHandler(0, () => {});

    // Keep the process alive while the transition plays
    $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(1));
  '';
in
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  system.primaryUser = host.username;
  system.stateVersion = 6;

  users.users.${host.username} = {
    name = host.username;
    home = host.homeDirectory;
  };
  
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true; # Makes the Touch ID prompt work inside terminal multiplexers (tmux, zellij)
  };

  # Swap left Ctrl and Fn on the built-in keyboard only (nix-darwin's system.keyboard applies to all
  # keyboards). hidutil mappings don't survive a reboot, so reapply at every login.
  launchd.user.agents.keyboard-mapping.serviceConfig = {
    ProgramArguments = [ "${builtinKeyboardMapping}" ];
    RunAtLoad = true;
  };
  
  system.defaults = {
    WindowManager = {
      StandardHideWidgets = true;
      StageManagerHideWidgets = true;
    };

    finder.CreateDesktop = false;

    # Disable Spotlight shortcuts (cmd-space, alt-cmd-space); Raycast is the launcher
    CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
      "64" = { enabled = false; value = { parameters = [ 32 49 1048576 ]; type = "standard"; }; };
      "65" = { enabled = false; value = { parameters = [ 32 49 1572864 ]; type = "standard"; }; };
    };
    
    dock = {
      autohide = true;
      tilesize = 36;
      magnification = false;
      show-recents = false;
      minimize-to-application = true;
      autohide-delay = 0.1;
      autohide-time-modifier = 0.3;
      persistent-apps = [];
      orientation = "right";
    };
  };

  programs._1password.enable = true;
  programs._1password-gui.enable = true;

  # Config lives at a stable path, so the launchd agent doesn't change (and restart AeroSpace,
  # which dumps all windows into one workspace) on every rebuild. build.sh runs reload-config instead.
  launchd.user.agents.aerospace.command = lib.mkForce
    "${config.services.aerospace.package}/Applications/AeroSpace.app/Contents/MacOS/AeroSpace --config-path /etc/aerospace.toml";

  environment.etc."aerospace.toml".source =
    (pkgs.formats.toml { }).generate "aerospace.toml" (filterNulls config.services.aerospace.settings);

  services.jankyborders = {
    enable = true;
    width = 4.0;
    active_color = borderGlow appearanceSettings.border.dark; # appearance script switches it per mode
    inactive_color = "0x00000000"; # transparent: hidden workspaces park windows in the bottom-right corner
    blur_radius = 10.0;
  };

  launchd.user.agents.appearance.serviceConfig = {
    ProgramArguments = [ "${pkgs.dark-mode-notify}/bin/dark-mode-notify" "${appearance}" ];
    KeepAlive = true;
    RunAtLoad = true;
  };

  services.aerospace.enable = true;
  services.aerospace.settings = {
    config-version = 2;

    gaps = {
      inner.horizontal = 12;
      inner.vertical = 12;
      outer.left = 8;
      outer.right = 8;
      outer.top = 8;
      outer.bottom = 8;
    };

    mode.main.binding = {
      alt-left = "focus left";
      alt-down = "focus down";
      alt-up = "focus up";
      alt-right = "focus right";

      alt-shift-left = "move left";
      alt-shift-down = "move down";
      alt-shift-up = "move up";
      alt-shift-right = "move right";

      alt-1 = "workspace 1";
      alt-2 = "workspace 2";
      alt-3 = "workspace 3";
      alt-4 = "workspace 4";
      alt-5 = "workspace 5";
      alt-6 = "workspace 6";
      alt-7 = "workspace 7";
      alt-8 = "workspace 8";
      alt-9 = "workspace 9";
      alt-0 = "workspace 10";
      
      alt-shift-1 = "move-node-to-workspace 1 --focus-follows-window";
      alt-shift-2 = "move-node-to-workspace 2 --focus-follows-window";
      alt-shift-3 = "move-node-to-workspace 3 --focus-follows-window";
      alt-shift-4 = "move-node-to-workspace 4 --focus-follows-window";
      alt-shift-5 = "move-node-to-workspace 5 --focus-follows-window";
      alt-shift-6 = "move-node-to-workspace 6 --focus-follows-window";
      alt-shift-7 = "move-node-to-workspace 7 --focus-follows-window";
      alt-shift-8 = "move-node-to-workspace 8 --focus-follows-window";
      alt-shift-9 = "move-node-to-workspace 9 --focus-follows-window";
      alt-shift-0 = "move-node-to-workspace 10 --focus-follows-window";
      
      alt-slash = "layout tiles horizontal vertical";

      alt-c = "close";
      alt-q = "exec-and-forget ${newTerminalWindow}";
      alt-e = "exec-and-forget ${newFinderWindow}";

      ctrl-alt-p = "exec-and-forget osascript -l JavaScript ${toggleAppearance}";
    };
  };

  environment.systemPackages = with pkgs; [
    ghostty-bin

    neovim
    helix
    tmux

    git
    lazygit
    github-cli
 
    claude-code
 
    docker
    docker-compose
    
    nodejs
    apify-cli

    raycast
    pinta

    google-chrome
    librewolf
 
    tailscale
    tailscale-gui

    spotify
    slack
    discord
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    build-users-group = "nixbld";
  };

  environment.systemPath = [
    "/run/current-system/sw/bin"
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.${host.username} = import ./home.nix;
  };
}
