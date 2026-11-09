# Dad's home-manager config: his GNOME look, declared so it survives reinstalls.
# Only the keys listed here are managed; everything else in his dconf is his.
{pkgs, ...}: {
  home = {
    username = "lux";
    homeDirectory = "/home/lux";
    stateVersion = "26.05";
    packages = [pkgs.gnomeExtensions.dash-to-panel];
  };

  dconf.settings = {
    "org/gnome/desktop/interface".color-scheme = "prefer-dark";
    "org/gnome/shell" = {
      enabled-extensions = ["dash-to-panel@jderose9.github.com"];
      favorite-apps = [
        "microsoft-edge.desktop"
        "chromium-browser.desktop"
        "org.gnome.Nautilus.desktop"
      ];
    };
    # TODO: dash-to-panel layout from his PC (dump of ~/.config/dconf/user).
  };
}
