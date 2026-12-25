# Dad's laptop: ASUS TUF Gaming A17 FA706IC (Ryzen 7 4800H, Radeon + RTX 3050).
# Clean install 2026-11-08: GPT, 1G ESP + ext4 root, systemd-boot.
{
  inputs,
  lib,
  ...
}: {
  imports = [
    ../profiles/dad-desktop.nix
    ./leptup-hardware.nix
    ../modules/system/power.nix
    inputs.self.nixosModules.nvidia
    inputs.nixos-hardware.nixosModules.common-pc-laptop
    inputs.nixos-hardware.nixosModules.common-pc-ssd
    inputs.nixos-hardware.nixosModules.common-cpu-amd
    inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/b8cb8520-6b97-4c62-8d93-a0e7453c9a6e";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/304D-904F";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  # The saved Wi-Fi profile was made under wpa_supplicant, and this laptop is
  # only reachable over Wi-Fi, so do not move it to iwd remotely.
  networking.networkmanager.wifi.backend = "wpa_supplicant";

  # Radeon drives the screen; the RTX 3050 renders on demand (PRIME offload).
  easyNvidia = {
    enable = true;
    withIntegratedGPU = true;
    desktopEnvironment = "gnome";
  };
  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:5:0:0";
    nvidiaBusId = "PCI:1:0:0";
  };
  hardware.nvidia.open = lib.mkForce false; # proprietary driver, so NVreg_EnableGpuFirmware=0 works

  boot.blacklistedKernelModules = ["btmtk"]; # MediaTek Bluetooth, off as on Lux's setup

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.05";
}
