{
  pkgs,
  inputs,
  ...
}: {
  imports = [
    # ../modules/system/kvm.nix
    ../modules/system/pipewire.nix
    ../modules/system/xserver.nix
    ../modules/system/zram.nix
    ../modules/networking/default.nix
    # The desktop (modules/gnome or modules/kde) is chosen per host.
    ../modules/nix-helpers/default.nix
    ../modules/docker/default.nix
    inputs.nix-flatpak.nixosModules.nix-flatpak
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      # splashImage = ./peakpx.png;
      # splashmode = "stretch";
      configurationLimit = 30;
    };
  };

  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    extra-substituters = ["https://claude-code.cachix.org"];
    extra-trusted-public-keys = ["claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="];
  };
  # auto-optimise-store = true;

  nixpkgs.config = {
    allowUnfree = true;
    # Workaround for https://github.com/nix-community/home-manager/issues/2942
    allowUnfreePredicate = _: true;
  };

  # Workaround for broken qgnomeplatform in unstable (issue #449595)
  nixpkgs.overlays = [
    (final: prev: {
      qgnomeplatform-qt6 = prev.emptyDirectory;
    })
  ];

  users = {
    defaultUserShell = pkgs.zsh;
    users = {
      lux = {
        isNormalUser = true;
        initialPassword = "jj";
        extraGroups = [
          "wheel"
          "networkmanager"
          "docker"
          "qemu-libvirtd"
          "libvirtd"
          "kvm"
          "adbusers"
          "video"
          "input"
        ];
      };
    };
  };

  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    enableCompletion = true;
    # history.extended = true;
  };
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withNodeJs = false;  # Not needed for LazyVim (Lua-native)
    withPython3 = false; # Not needed for LazyVim (Lua-native)
  };
  # programs.nix-index.enableZshIntegration = true;
  # programs.carapace.enableZshIntegration = true;
  # programs.atuin.enableZshIntegration = true;

  services.openssh = {
    enable = true;
    settings = {
      X11Forwarding = false; # Disabled for Wayland-first system; X11 forwarding doesn't work well with Wayland
      PermitRootLogin = "no"; # disable root login
      PasswordAuthentication = true; # disable (i enabled it) password login
    };
    # openFirewall = true;
  };
  services.flatpak = {
    enable = true;
    packages = [
      "com.github.tchx84.Flatseal"
      "net.mkiol.SpeechNote"
      "net.mkiol.SpeechNote.Addon.nvidia"
      # "io.github.everestapi.Olympus"
    ];
    overrides = {
      global = {
        # Force Wayland by default
        Context.sockets = [
          "wayland"
          "!x11"
          "!fallback-x11"
        ];
      };
    };
  };

  fonts = {
    fontDir.enable = true;
    fontconfig.enable = true;
    packages = with pkgs; [
      nerd-fonts.commit-mono
      # commitmonolux
      # customFont
      # pkgs.monolisa-nerdfonts
    ];
  };

  time.timeZone = "Asia/Kolkata";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # services.qemuGuest.enable=true;
  boot.kernel.sysctl = {
    "kernel.sysrq" = 1; # press alt+sysreq+f to trigger oom killer
    # Desktop responsiveness tweaks
    "vm.dirty_ratio" = 5; # Start forced writeback at 5% dirty pages (smoother I/O)
    "vm.dirty_background_ratio" = 3; # Start background writeback at 3%
    "vm.dirty_writeback_centisecs" = 1500; # Writeback interval 15s (spread out writes)
    "kernel.sched_autogroup_enabled" = 1; # Group processes by TTY for desktop responsiveness
    # ZRAM-aware memory management
    "vm.swappiness" = 180; # Aggressively use ZRAM swap (it's just compressed RAM, very fast)
    "vm.watermark_boost_factor" = 0; # Prevent kswapd from over-reclaiming
    "vm.watermark_scale_factor" = 125; # Wake kswapd earlier so it works gradually
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.11";
}
