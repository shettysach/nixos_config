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

  programs.dank-calendar = {
    enable = true;
    systemd.enable = true;
  };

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

  systemd.user.services.clipcat.Unit.After = ["graphical-session.target"];
  services.clipcat = {
    enable = true;
    enableSystemdUnit = true;
    # Track only regular Ctrl+C clipboard changes. Watching and synchronizing
    # the Primary selection causes one file copy to be observed twice.
    daemonSettings = {
      synchronize_selection_with_clipboard = false;
      watcher.enable_primary = false;
    };
    menuSettings = {
      server_endpoint = "/run/user/1000/clipcat/grpc.sock";
      finder = "fuzzel";
      fuzzel = {
        menu_length = 10;
        menu_prompt = "❯ ";
        extra_arguments = ["--width=50"];
      };
    };
  };
}
