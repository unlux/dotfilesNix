# Turns the NVIDIA GPU off completely. Hosts can boot that way by default
# (`easyNvidia.gpuOff`); the others get it as the "battery" boot entry.
{
  config,
  lib,
  ...
}: let
  cfg = config.easyNvidia;
in {
  options.easyNvidia.gpuOff = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Load no NVIDIA driver and remove the GPU from the PCI bus at boot.";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.gpuOff {
      # Disable the entire easyNvidia module tree (driver, prime offload, de-compat)
      easyNvidia.enable = lib.mkForce false;
      # Hosts may set this to true unconditionally
      easyNvidia.vaapi.enable = lib.mkForce false;

      # Blacklist all NVIDIA and nouveau kernel modules
      boot.blacklistedKernelModules = [
        "nvidia"
        "nvidia_drm"
        "nvidia_modeset"
        "nvidia_uvm"
        "nouveau"
        "nova_core" # the in-kernel successor to nouveau
        "nvidiafb"
        "rivafb"
        "rivatv"
      ];

      # Belt-and-suspenders: modprobe blacklist + disable nouveau modesetting
      boot.extraModprobeConfig = lib.mkAfter ''
        blacklist nouveau
        options nouveau modeset=0
      '';

      # Remove all NVIDIA PCI devices on boot — physically powers off the GPU
      # Vendor 0x10de = NVIDIA. Each rule targets a different device class:
      #   0x0c0330 = USB xHCI controller, 0x0c8000 = USB Type-C UCSI,
      #   0x040300 = audio controller,     0x03xxxx = VGA/3D controller
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c0330", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c8000", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", ATTR{power/control}="auto", ATTR{remove}="1"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="1"
      '';

      # Sunshine depends on NVENC — can't run without the NVIDIA GPU
      services.sunshine.enable = lib.mkForce false;
    })

    (lib.mkIf (!cfg.gpuOff) {
      specialisation.battery.configuration = {
        system.nixos.tags = ["battery"];
        easyNvidia.gpuOff = true;
        # Remove 80% charge cap — need full capacity for travel
        services.tlp.settings.STOP_CHARGE_THRESH_BAT1 = lib.mkForce 100;
      };
    })
  ];
}
