{
  config,
  lib,
  pkgs,
  ...
}:

let
  host = import ./host.nix;
  appearanceSettings = import ./appearance.nix;

  # "#RRGGBB" or "#RRGGBBAA" -> JankyBorders' "glow(0xAARRGGBB)"
  borderGlow =
    hex:
    let
      rgb = builtins.substring 1 6 hex;
      alpha = if builtins.stringLength hex == 9 then builtins.substring 7 2 hex else "ff";
    in
    "glow(0x${alpha}${rgb})";

  # Wallpapers come from gitignored files in the repo root, per mode:
  #   wallpaper-{dark,light}.*  used as is
  #   wallpaper.*               used for both, darkened (dark) or lightened (light) by an overlay
  #                             whose strength is set in appearance.nix
  #   neither                   solid #000000 (dark) or #FFFFFF (light)
  findImage =
    base:
    let
      matches = builtins.filter (name: builtins.match "${base}\\.[^.]+" name != null) (
        builtins.attrNames (builtins.readDir ../.)
      );
    in
    if matches == [ ] then null else ../. + "/${builtins.head matches}";

  mkWallpaper =
    mode: color:
    let
      overlayAlpha = toString (appearanceSettings.wallpaperOverlay.${mode} / 100.0);
      own = findImage "wallpaper-${mode}";
      base = findImage "wallpaper";
      magick =
        args:
        pkgs.runCommand "wallpaper-${mode}.png" {
          nativeBuildInputs = [ pkgs.imagemagick ];
        } "magick ${args} PNG32:$out";
    in
    if own != null then
      own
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
          {
            HIDKeyboardModifierMappingSrc = leftCtrl;
            HIDKeyboardModifierMappingDst = fn;
          }
          {
            HIDKeyboardModifierMappingSrc = fn;
            HIDKeyboardModifierMappingDst = leftCtrl;
          }
        ];
      };
    in
    pkgs.writeShellScript "builtin-keyboard-mapping" ''
      /usr/bin/hidutil property --set '{"UserKeyMapping":[]}' >/dev/null
      /usr/bin/hidutil property --matching '{"Built-In":true}' --set '${mapping}' >/dev/null
    '';


  startAtLogin = app: {
    serviceConfig = {
      ProgramArguments = [ "/usr/bin/open" "-g" "-a" "/Applications/Nix Apps/${app}.app" ];
      RunAtLoad = true;
    };
  };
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

  # Start these apps at login, in the background. Uses the /Applications/Nix Apps copies, so
  # permissions granted to them (e.g. Accessibility) apply.
  launchd.user.agents.KeepingYouAwake = startAtLogin "KeepingYouAwake";
  launchd.user.agents.UnnaturalScrollWheels = startAtLogin "UnnaturalScrollWheels";
  launchd.user.agents.boringNotch = startAtLogin "boringNotch";

  system.defaults = {
    WindowManager = {
      StandardHideWidgets = true;
      StageManagerHideWidgets = true;
    };

    finder.CreateDesktop = false;

    # Disable Spotlight shortcuts (cmd-space, alt-cmd-space); Raycast is the launcher
    CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
      "64" = {
        enabled = false;
        value = {
          parameters = [
            32
            49
            1048576
          ];
          type = "standard";
        };
      };
      "65" = {
        enabled = false;
        value = {
          parameters = [
            32
            49
            1572864
          ];
          type = "standard";
        };
      };
    };

    # Boring Notch lives in the read-only nix store, so its self-updater can't work
    CustomUserPreferences."theboringteam.boringnotch".SUEnableAutomaticChecks = false;

    # Hide menu bar icons
    CustomUserPreferences."theboringteam.boringnotch".menubarIcon = false;
    CustomUserPreferences."com.theron.UnnaturalScrollWheels".ShowMenuBarIcon = false;
    CustomUserPreferences."com.apple.Spotlight".MenuItemHidden = 1; # applies after Spotlight restarts (or relogin)

    dock = {
      autohide = true;
      tilesize = 36;
      magnification = false;
      show-recents = false;
      minimize-to-application = true;
      autohide-delay = 0.1;
      autohide-time-modifier = 0.3;
      persistent-apps = [ ];
      orientation = "right";
    };
  };

  programs._1password.enable = true;
  programs._1password-gui.enable = true;

  # AeroSpace reads its config from ~/.config/aerospace/aerospace.toml (dots/config/aerospace).
  # Without --config-path the launchd agent doesn't change (and restart AeroSpace, which dumps all
  # windows into one workspace) on every rebuild; build.sh runs reload-config instead.
  services.aerospace.enable = true;
  launchd.user.agents.aerospace.command =
    lib.mkForce "${config.services.aerospace.package}/Applications/AeroSpace.app/Contents/MacOS/AeroSpace";

  services.jankyborders = {
    enable = true;
    width = 4.0;
    active_color = borderGlow appearanceSettings.border.dark; # appearance script switches it per mode
    inactive_color = "0x00000000"; # transparent: hidden workspaces park windows in the bottom-right corner
    blur_radius = 10.0;
  };

  launchd.user.agents.appearance.serviceConfig = {
    ProgramArguments = [
      "${pkgs.dark-mode-notify}/bin/dark-mode-notify"
      "${appearance}"
    ];
    KeepAlive = true;
    RunAtLoad = true;
  };

  environment.systemPackages = with pkgs; [
    # Term, editors, multiplexers
    ghostty-bin
    neovim
    ripgrep # telescope live grep
    yazi
    btop
    jq
    wget
    visidata
    w3m
    presenterm
    libqalculate
    # Language servers and formatters used by the neovim config
    typescript-language-server
    typescript
    prettierd
    eslint_d
    lua-language-server
    stylua
    nixd
    nixfmt
    go
    gopls
    openscad-lsp
    helix
    tmux

    # Source control
    git
    lazygit
    delta
    github-cli

    # Containerization
    docker
    colima
    docker-compose
    lazydocker

    # CLI
    nodejs
    apify-cli
    claude-code
    codex
    opencode
    pi-coding-agent
    fastfetch

    # System interface
    raycast
    choose-gui # app launcher on cmd-space (dots/config/aerospace/launcher.sh)
    keepingyouawake
    unnaturalscrollwheels
    (callPackage ./boring-notch.nix { })

    # Browsers
    google-chrome
    librewolf

    # Networking
    tailscale
    tailscale-gui

    # General applications
    pinta
    openscad-unstable
    spotify
    slack
    discord
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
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
