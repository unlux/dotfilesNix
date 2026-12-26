# Dad's home-manager config: his GNOME look, declared so it survives reinstalls.
# Only the keys listed here are managed; everything else in his dconf is his.
# Values come from his PC's own dconf (backup of 2026-11-07).
{
  config,
  inputs,
  pkgs,
  ...
}: let
  # Dad's browser. Bookmarks and extensions live in his profile, not here, so
  # extensions update themselves. Helium itself updates with
  # `nix flake update helium` and a rebuild. Widevine is for streaming sites.
  # New tabs open his start page, a local file, so they work offline.
  helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.helium-widevine.override {
    commandLineArgs = "--ozone-platform-hint=auto --custom-ntp=file://${config.home.homeDirectory}/.config/start-page/index.html";
  };
  rustdesk = inputs.nixpkgs-fresh.legacyPackages.${pkgs.stdenv.hostPlatform.system}.rustdesk-flutter;

  # dash-to-panel keys its per-screen settings by "<vendor>-<serial>".
  screens = [
    "PHL-UHB1312029327" # the PC's Philips monitor
    "AUO-0x00000000" # leptup's built-in panel, which reports no serial
  ];
  perScreen = value: builtins.toJSON (pkgs.lib.genAttrs screens (_: value));

  element = position: visible: name: {
    element = name;
    inherit visible position;
  };
in {
  home = {
    stateVersion = "26.05";
    packages = [
      pkgs.gnomeExtensions.dash-to-panel
      helium
      rustdesk
    ];
  };

  # Lets Lux help over RustDesk while Dad is logged in. It runs as Dad, not as
  # the root service, so it never reaches Lux's session or the login screen.
  # The server, its key and the password are set in ~/.config/rustdesk.
  systemd.user.services.rustdesk = {
    Unit = {
      Description = "RustDesk, for remote help";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${rustdesk}/bin/rustdesk --server";
      Restart = "on-failure";
      RestartSec = 10;
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  dconf.settings = {
    "org/gnome/desktop/interface".color-scheme = "prefer-dark";
    "org/gnome/desktop/peripherals/keyboard".numlock-state = true;

    # Suspending on AC cut off prints and long copies on the PC.
    "org/gnome/settings-daemon/plugins/power".sleep-inactive-ac-type = "nothing";

    "org/gnome/shell" = {
      enabled-extensions = ["dash-to-panel@jderose9.github.com"];
      favorite-apps = [
        "helium.desktop"
        "microsoft-edge.desktop"
        "chromium-browser.desktop"
        "org.gnome.Nautilus.desktop"
      ];
    };

    # One taskbar along the bottom: apps left, clock and system menu right.
    "org/gnome/shell/extensions/dash-to-panel" = {
      appicon-margin = 8;
      appicon-padding = 4;
      dot-position = "BOTTOM";
      panel-positions = perScreen "BOTTOM";
      panel-sizes = perScreen 32;
      panel-lengths = perScreen 100;
      panel-anchors = perScreen "MIDDLE";
      panel-element-positions = perScreen (
        map (element "stackedTL" false) ["showAppsButton" "activitiesButton"]
        ++ map (element "stackedTL" true) ["leftBox" "taskbar"]
        ++ map (element "stackedBR" true) ["centerBox" "rightBox" "dateMenu" "systemMenu" "desktopButton"]
      );
    };
  };
}
