{
  pkgs,
  lib,
  ...
}: {
  home.packages = lib.attrValues {
    inherit (pkgs) wlr-randr wl-mirror wl-clipboard;
    inherit (pkgs.kdePackages) dolphin gwenview okular;
  };

  services.kdeconnect = {
    enable = true;
    indicator = true;
  };

  services.tailscale-systray.enable = true;

  services.wpaperd.enable = true;

  services.mako = {
    enable = true;
    settings = {
      layer = "overlay";
      default-timeout = 5000;
      border-size = 1;
      ignore-timeout = false;

      width = 350;
      height = 350;
      max-icon-size = 80;
      padding = 16;
    };
  };

  # services.safeeyes.enable = true;

  services.gammastep = {
    enable = true;
    tray = true;
    provider = "manual";
    dawnTime = "05:00-07:00";
    duskTime = "18:00-21:00";
    temperature.night = 2700;
  };
}
