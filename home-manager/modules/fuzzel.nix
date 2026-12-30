{
  pkgs,
  config,
  ...
}: {
  programs.fuzzel = {
    enable = true;

    settings = {
      main = {
        width = 35;
        lines = 10;
        minimal-lines = true;
        horizontal-pad = 10;
        vertical-pad = 10;
        inner-pad = 5;
        line-height = 20;
        image-size-ratio = 1;
        prompt = "❯ ";
      };

      border = {
        width = 1;
        radius = 0;
      };

      key-bindings = {
        prev = "none";
        next = "none";
        prev-with-wrap = "Up Control+p";
        next-with-wrap = "Down Control+n";
      };
    };
  };

  wayland.windowManager.niri.settings.binds = let
    fuzzel = "${config.programs.fuzzel.package}/bin/fuzzel";
    bash = "${pkgs.bash}/bin/bash";
  in {
    "Mod+D".spawn = [fuzzel];
    "Mod+M".spawn = [bash "${../dots/scripts/power_menu}" fuzzel "--dmenu"];
    "Mod+I".spawn = [bash "${../dots/scripts/network_menu}" fuzzel "--dmenu"];
    "Mod+P".spawn = [bash "${../dots/scripts/media_menu}" fuzzel "--dmenu"];
    "Mod+A".spawn = ["${pkgs.pwmenu}/bin/pwmenu" "-l" "fuzzel" "-s" "2"];
    "Mod+B".spawn = ["${pkgs.bzmenu}/bin/bzmenu" "-l" "fuzzel" "-s" "2"];
    "Mod+C".spawn = ["${config.services.clipcat.package}/bin/clipcat-menu"];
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
