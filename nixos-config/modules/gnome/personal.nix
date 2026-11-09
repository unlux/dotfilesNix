# Lux's personal GNOME setup: app debloat, extensions and dconf (home-manager).
# Import alongside ./default.nix on Lux's own GNOME hosts.
{...}: {
  imports = [
    ./debloat.nix
    ./extensions.nix
    ./dconf.nix
  ];
}
