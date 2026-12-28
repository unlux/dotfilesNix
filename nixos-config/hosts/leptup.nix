# Dad's laptop, shared with Lux's work: ASUS TUF Gaming A17 FA706IC (Ryzen 7 4800H, Radeon + RTX 3050).
# Clean install 2026-11-08: GPT, 1G ESP + ext4 root, systemd-boot.
{
  inputs,
  lib,
  pkgs,
  username,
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

  # Dad logs in as himself. Lux's account keeps the work setup, and he is not in
  # `wheel` because that would let his account read it.
  users.users.${username} = {
    uid = 1001;
    description = "Subhash"; # shown on the login screen
  };
  users.users.lux.linger = true; # T3 and the work services run without a login

  # Lux is often connected over SSH. Without this, GNOME would ask Dad for
  # Lux's password to shut down or restart.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (subject.user == "${username}" && subject.local && subject.active &&
          (action.id == "org.freedesktop.login1.power-off-multiple-sessions" ||
           action.id == "org.freedesktop.login1.reboot-multiple-sessions")) {
        return polkit.Result.YES;
      }
    });
  '';

  # Closing the lid while plugged in must not stop Lux's work. On battery it
  # still suspends.
  services.logind.settings.Login.HandleLidSwitchExternalPower = "ignore";

  # Remote login over RDP, for when nobody is at the laptop to approve RustDesk.
  # It opens the login screen in a session of its own. The firewall does not open
  # 3389, so only the tailnet (a trusted interface) reaches it. The certificate
  # and RDP password are set once with `grdctl --system`, in
  # /var/lib/gnome-remote-desktop.
  systemd.services.gnome-remote-desktop.wantedBy = ["graphical.target"];

  # GNOME suspends after 15 idle minutes even on mains power, which would cut off
  # remote access. Dad's account already had this; make it every account's default.
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.settings-daemon.plugins.power]
    sleep-inactive-ac-type='nothing'
  '';

  # The saved Wi-Fi profile was made under wpa_supplicant, and this laptop is
  # only reachable over Wi-Fi, so do not move it to iwd remotely.
  networking.networkmanager.wifi.backend = "wpa_supplicant";

  # The NVIDIA GPU stays off, for stability. The Radeon drives the built-in
  # screen and HDMI; only a USB-C display needs the NVIDIA one. For GPU work run
  # `sudo reboot-gpu`, or pick the "nvidia" entry in the boot menu. The next
  # normal reboot turns the GPU off again.
  easyNvidia = {
    enable = true;
    gpuOff = lib.mkDefault true;
    withIntegratedGPU = true;
    desktopEnvironment = "gnome";
  };
  specialisation.nvidia.configuration = {
    system.nixos.tags = ["nvidia"];
    easyNvidia.gpuOff = false;
  };
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "reboot-gpu" ''
      set -eu
      gen=$(readlink /nix/var/nix/profiles/system | sed -E 's/^system-([0-9]+)-link$/\1/')
      exec systemctl reboot --boot-loader-entry="nixos-generation-$gen-specialisation-nvidia.conf" "$@"
    '')
  ];
  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:5:0:0";
    nvidiaBusId = "PCI:1:0:0";
  };
  hardware.nvidia.open = lib.mkForce false; # proprietary driver, so NVreg_EnableGpuFirmware=0 works

  boot.blacklistedKernelModules = ["btmtk"]; # MediaTek Bluetooth, off as on Lux's setup

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.05";
}
