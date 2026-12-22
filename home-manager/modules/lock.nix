{
  lib,
  pkgs,
  config,
  ...
}: let
  systemctl = "${pkgs.systemd}/bin/systemctl";
  lockCmd = "${systemctl} --user start hyprlock.service";
  niri = "${config.wayland.windowManager.niri.package}/bin/niri";
in {
  programs.hyprlock = let
    centeredLabel = {
      font_family = config.stylix.fonts.sansSerif.name;
      color = "rgb(${config.lib.stylix.colors.base05})";
      halign = "center";
      valign = "center";
      shadow_passes = 2;
    };
  in {
    enable = true;
    settings = {
      general = {
        hide_cursor = false;
        ignore_empty_input = true;
        immediate_render = true;
      };

      label = [
        (centeredLabel
          // {
            text = "$TIME";
            font_size = 240;
            position = "0, 65";
          })
        (centeredLabel
          // {
            text = ''cmd[update:60000] ${pkgs.coreutils}/bin/date +"%A, %d %B %Y"'';
            font_size = 48;
            position = "0, -125";
          })
      ];

      input-field = {
        size = "300, 60";
        fade_on_empty = true;
        position = "0, -240";
        halign = "center";
        valign = "center";
      };
    };
  };

  # Hyprlock runs in the foreground. Start it separately so swayidle can keep handling events.
  systemd.user.services.hyprlock = {
    Unit = {
      Description = "Hyprlock screen locker";
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "exec";
      ExecStart = "${lib.getExe config.programs.hyprlock.package} --grace 5";
    };
  };

  services.swayidle = {
    enable = true;
    systemdTargets = ["graphical-session.target"];

    events = {
      "before-sleep" = lockCmd;
      "lock" = lockCmd;
    };

    timeouts = [
      {
        timeout = 180;
        command = lockCmd;
      }
      {
        timeout = 300;
        command = "${niri} msg action power-off-monitors";
        resumeCommand = "${niri} msg action power-on-monitors";
      }
      {
        timeout = 1200;
        command = "${systemctl} hibernate";
      }
    ];
  };

  systemd.user.services.keep-awake = {
    Unit = {
      Description = "Prevent sleep while remote access is needed";
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=sleep --mode=block --why=\"Remote access\" ${pkgs.coreutils}/bin/sleep infinity";
    };
  };
}
