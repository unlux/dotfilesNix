# Reconstructed 2026-11-09. The original was imported by base.nix from commit
# 8c3bcd8 (2026-03-23) but never committed, and was lost when leptup was wiped.
# This is a minimal Plasma 6 setup so the flake evaluates; extend as needed.
{pkgs, ...}: {
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    elisa
    khelpcenter
  ];
}
