# Dad's desktop, shared by `pc` and `leptup`.
#
# Reproduces what the PC actually ran (commit b3bc17c plus its local patches
# from 2025-05-19), on stable nixpkgs. Deliberately independent of
# hosts/base.nix and Lux's dev modules, so changes there cannot break it.
# Bootloader, kernel, hardware and stateVersion stay in the host files.
{
  inputs,
  lib,
  pkgs,
  hostname,
  username,
  ...
}: let
  rustdesk = inputs.nixpkgs-fresh.legacyPackages.${pkgs.stdenv.hostPlatform.system}.rustdesk-flutter;
in {
  imports = [
    ../modules/system/pipewire.nix
    ../modules/system/xserver.nix
    ../modules/system/zram.nix
    ../modules/gnome/default.nix
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.home-manager-stable.nixosModules.default
  ];

  nix.settings.experimental-features = ["nix-command" "flakes"];
  nixpkgs.config = {
    allowUnfree = true;
    allowUnfreePredicate = _: true;
  };

  # --- Users -----------------------------------------------------------------
  users = {
    defaultUserShell = pkgs.zsh;
    # Dad's account. On `pc` that is `lux`, so there these two merge into one; on
    # `leptup` he has his own. No passwords here: this repo is public. After a
    # reinstall, set them with `nixos-enter --root /mnt -c "passwd <user>"`
    # before the first boot.
    users = lib.mkMerge [
      {
        ${username} = {
          isNormalUser = true;
          extraGroups = ["networkmanager" "video"];
        };
      }
      # Lux administers every family host.
      {
        lux = {
          isNormalUser = true;
          uid = 1000;
          extraGroups = ["wheel" "networkmanager" "video"];
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAD+teOhPuZYB+GNNV6eMP/MxGlPn/FIUwDzgobJePGE lux@macbook"
          ];
        };
      }
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = {inherit inputs;};
    users.${username} = import ./dad-home.nix;
  };

  # --- Networking (the PC's May 2025 modules/networking) ----------------------
  networking = {
    hostName = hostname;
    networkmanager = {
      enable = true;
      wifi.backend = lib.mkDefault "iwd";
    };
    firewall = {
      enable = true;
      allowedTCPPorts = [22 80 443 22000 21027 3131];
      allowedUDPPorts = [22 80 443 22000 21027 3131 41641];
      allowedTCPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
      allowedUDPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
      checkReversePath = "loose";
      trustedInterfaces = ["tailscale0"];
    };
  };

  services.tailscale = {
    enable = true;
    extraUpFlags = ["--shields-up" "--operator=lux" "--ssh"];
  };

  services.openssh = {
    enable = true;
    settings = {
      X11Forwarding = true;
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # --- Printing: HP LaserJet M1005 over USB ----------------------------------
  services.printing = {
    enable = true;
    drivers = [pkgs.hplipWithPlugin];
  };
  hardware.printers = {
    ensurePrinters = [
      {
        name = "HP-LaserJet-M1005";
        description = "Hewlett-Packard HP LaserJet M1005";
        deviceUri = "hp:/usb/HP_LaserJet_M1005?serial=KJ69PN2";
        model = "HP/hp-laserjet_m1005.ppd.gz";
      }
    ];
    ensureDefaultPrinter = "HP-LaserJet-M1005";
  };

  # --- RustDesk ---------------------------------------------------------------
  # Runs as whoever is logged in on the screen, not as the root service, so each
  # account is its own device and the login screen is never reachable. RustDesk
  # makes its ID from the network card, so a second account on one machine needs
  # its own `id` in RustDesk.toml. The server, ID and password are set in
  # ~/.config/rustdesk; without that file it does not start, because it would
  # register with RustDesk's public server.
  systemd.user.services.rustdesk = {
    description = "RustDesk, for remote access";
    after = ["graphical-session.target"];
    partOf = ["graphical-session.target"];
    wantedBy = ["graphical-session.target"];
    enableDefaultPath = false; # keep the session's own PATH
    unitConfig.ConditionPathExists = "%h/.config/rustdesk/RustDesk2.toml";
    serviceConfig = {
      ExecStart = "${rustdesk}/bin/rustdesk --server";
      Restart = "on-failure";
      RestartSec = 10;
    };
  };

  # --- Shell and editor -------------------------------------------------------
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    enableCompletion = true;
  };
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  # nix-ld lets downloaded Linux binaries run (the PC's nix-helpers module).
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [gcc stdenv.cc.cc zlib fuse3 icu nss openssl curl expat libunwind];
  };

  # --- Flatpak ----------------------------------------------------------------
  services.flatpak = {
    enable = true;
    packages = ["com.github.tchx84.Flatseal"];
    overrides.global.Context.sockets = ["wayland" "!x11" "!fallback-x11"];
  };

  # --- Fonts, time, locale ----------------------------------------------------
  fonts = {
    fontDir.enable = true;
    fontconfig.enable = true;
    packages = [pkgs.nerd-fonts.commit-mono];
  };

  time.timeZone = "Asia/Kolkata";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: "en_IN");

  boot.kernel.sysctl."kernel.sysrq" = 1; # alt+sysrq+f triggers the OOM killer

  # Open files in the same apps as on his PC. System-wide defaults, so what he
  # picks in "Open with" still wins.
  xdg.mime.defaultApplications = {
    "image/jpeg" = "org.gnome.Loupe.desktop";
    "image/png" = "org.gnome.Loupe.desktop";
    "audio/mpeg" = "org.gnome.Totem.desktop";
    "video/mp4" = "org.gnome.Totem.desktop";
    "application/pdf" = "org.gnome.Evince.desktop";
    "application/zip" = "org.gnome.FileRoller.desktop";
    "text/html" = "helium.desktop";
    "x-scheme-handler/http" = "helium.desktop";
    "x-scheme-handler/https" = "helium.desktop";
  };

  # --- Packages (the PC's list) -----------------------------------------------
  environment.systemPackages = with pkgs; [
    # apps Dad uses
    microsoft-edge # his old browser, kept until he is settled in Helium (dad-home.nix)
    chromium
    wezterm
    mpv
    gnome-software
    flatpak
    # GNOME 50 ships Showtime and Papers instead and no archive manager. These
    # are the ones he knows.
    totem
    evince
    file-roller

    rustdesk

    # tools
    home-manager
    python3
    bat
    fastfetch
    fzf
    gnumake
    rsync
    wget
    yadm
    git
    file
    gawk
    tree
    appimage-run
    ntfs3g
    p7zip
    unzip
    zip
    lshw
    pciutils
    usbutils
    xdg-utils
    btop
    iotop
    carapace
    vivid
    zoxide
    tcpdump
    inetutils
    rclone

    # nix helpers
    nix-output-monitor
    nh
    nvd
    nixpkgs-fmt
    alejandra
  ];
}
