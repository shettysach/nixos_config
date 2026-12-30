{
  lib,
  pkgs,
  config,
  ...
}: let
  mediaArt = pkgs.callPackage ../dots/waybar/media-art.nix {};
in {
  programs.waybar = {
    enable = true;
    systemd = {
      enable = true;
      targets = ["graphical-session.target"];
    };
    style = lib.mkAfter (builtins.readFile ../dots/waybar/style.css);
    settings = {
      mainBar = {
        layer = "top";
        position = "top";

        margin-top = 0;
        margin-bottom = 0;
        margin-right = 0;
        margin-left = 0;

        modules-left = [
          "clock"
          "cpu"
          "memory"
          "disk#one"
          "cffi/media-art"
        ];

        modules-center = ["niri/workspaces"];

        modules-right = ["tray" "idle_inhibitor" "backlight" "bluetooth" "wireplumber#sink" "wireplumber#source" "network" "battery"];

        clock = {
          format = "{:%b %d %a %H:%M} · ";
          tooltip-format = "<tt><small>{calendar}</small></tt>";
        };

        cpu = {
          states = {
            good = 0;
            warning = 70;
            critical = 90;
          };
          interval = 10;
          format = " {usage:02}% · ";
        };

        memory = {
          states = {
            good = 0;
            warning = 70;
            critical = 85;
          };
          interval = 10;
          format = " {:02}% · ";
        };

        "disk#one" = {
          states = {
            good = 0;
            warning = 70;
            critical = 95;
          };
          interval = 30;
          format = "󰋊 {percentage_used:02}%";
          path = "/";
        };

        tray = {
          icon-size = 16;
          spacing = 8;
        };

        bluetooth = {
          format = "󰂯 {status} · ";
          format-connected-battery = "󰂱 {device_battery_percentage}% · ";
          tooltip-format-connected = "{device_enumerate}";
          tooltip-format-enumerate-connected = "{device_alias}\t{device_address}";
          on-click = "${pkgs.bzmenu}/bin/bzmenu -l fuzzel -s 2";
        };

        idle_inhibitor = {
          format = " · {icon} · ";
          format-icons = {
            activated = "󱙱";
            deactivated = "󰌾";
          };
        };

        backlight = {
          format = "{icon} {percent:02}% · ";
          format-icons = ["󰃚" "󰃛" "󰃜"];
        };

        "wireplumber#sink" = {
          format = "{icon} {volume:02}% · ";
          format-icons = ["󰕿" "󰖀" "󰕾"];
          format-muted = "󰝟 mute · ";
          on-click = "pavucontrol -t 3";
          on-click-right = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
        };

        "wireplumber#source" = {
          node-type = "Audio/Source";
          format = "󰍬 {volume}% · ";
          format-muted = "󰍭 mute · ";
          on-click = "pavucontrol -t 4";
          on-click-right = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
        };

        "cffi/media-art" = {
          module_path = "${mediaArt}/lib/media-art.so";
          on-click = "${lib.getExe pkgs.playerctl} play-pause";
          on-double-click = "${pkgs.bash}/bin/bash ${../dots/scripts/media_menu} ${config.programs.fuzzel.package}/bin/fuzzel --dmenu";
          on-click-right = "${lib.getExe pkgs.playerctl} next";
        };

        network = {
          format-wifi = "{icon} {signalStrength:02}% · ";
          format-icons = ["󰤯" "󰤟" "󰤢" "󰤥" "󰤨"];
          format-ethernet = "󰈀 {ifname} · ";
          format-disconnected = "󰤮 none · ";
          tooltip-format = "{essid} - {ifname}";
          tooltip-format-disconnected = "Disconnected";
          interval = 30;
          on-click = "${pkgs.bash}/bin/bash ${../dots/scripts/network_menu} ${config.programs.fuzzel.package}/bin/fuzzel --dmenu";
        };

        battery = {
          states = {
            good = 80;
            warning = 50;
            critical = 20;
          };
          format = "{icon} {capacity:02}%";
          format-icons = {
            default = ["󰂎" "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹"];
            charging = "󱐋";
          };
          format-charging = "{icon} {capacity:02}%";
          events = {
            on-discharging-warning = "notify-send -u low 'BATTERY LOW' -t 60000";
            on-discharging-critical = "notify-send -u critical 'BATTERY CRITICAL' -t 60000";
          };
          interval = 30;
        };
      };
    };
  };
}
