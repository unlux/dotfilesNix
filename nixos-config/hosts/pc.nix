# Dad's desktop PC: Gigabyte H410M S2, Intel, GeForce GT 710 (nouveau).
{pkgs, ...}: {
  imports = [
    ../profiles/dad-desktop.nix
    ./pc-hardware.nix
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      configurationLimit = 30;
    };
  };

  boot.kernelPackages = pkgs.linuxPackages_6_6; # 6.6 LTS, as the PC has run since 2025-05

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true; # needed on Wayland
    openFirewall = true;
    package = pkgs.sunshine.override {cudaSupport = true;};
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.11";
}
