{
  pkgs,
  config,
  lib,
  ...
}: {
  wayland.windowManager.niri = {
    enable = true;
    package = pkgs.niri;

    settings = {
      overview.workspace-shadow.off = {};
      _children = [
        {
          layer-rule._children = [
            {match._props.namespace = "^wpaperd-";}
            {place-within-backdrop = true;}
          ];
        }
        {
          window-rule._children = [
            {draw-border-with-background = false;}
            {default-column-width.proportion = 0.5;}
            {open-maximized-to-edges = true;}
            {exclude._props.is-floating = true;}
          ];
        }
      ];

      prefer-no-csd = {};

      environment = {
        CLUTTER_BACKEND = "wayland";
        GDK_BACKEND = "wayland,x11";
        SDL_VIDEODRIVER = "wayland";
        MOZ_ENABLE_WAYLAND = "1";
        NIXOS_OZONE_WL = "1";

        WLR_NO_HARDWARE_CURSORS = "1";

        XDG_SESSION_TYPE = "wayland";
        XDG_CURRENT_DESKTOP = "niri";
      };

      hotkey-overlay.skip-at-startup = {};
      input.focus-follows-mouse = {};
      input.touchpad.tap = {};

      cursor = lib.optionalAttrs (config.stylix.cursor != null) {
        xcursor-size = config.stylix.cursor.size;
        xcursor-theme = config.stylix.cursor.name;
      };
      layout.focus-ring.off = {};
      layout.border = {
        on = {};
        width = 1;
        active-color = config.lib.stylix.colors.withHashtag.base0D;
        inactive-color = config.lib.stylix.colors.withHashtag.base03;
      };
      layout.gaps = 0;
      layout.background-color = "transparent";

      animations.slowdown = 0.5;

      input.mod-key = "Alt";
      input.mod-key-nested = "Super";

      binds = {
        "Mod+Return".spawn = ["ghostty" "+new-window"];

        "Mod+Backspace".close-window = {};

        "Mod+Escape".toggle-keyboard-shortcuts-inhibit = {};

        "Mod+Q".spawn = ["systemctl" "--user" "kill" "--signal=SIGUSR1" "--kill-whom=main" "waybar.service"];

        "Mod+K".focus-window-or-workspace-up = {};
        "Mod+J".focus-window-or-workspace-down = {};
        "Mod+H".focus-column-left = {};
        "Mod+L".focus-column-right = {};
        "Mod+F".fullscreen-window = {};

        "Mod+Backslash".maximize-window-to-edges = {};
        "Mod+O".toggle-overview = {};

        "Mod+Shift+H".move-column-left = {};
        "Mod+Shift+J".move-window-down-or-to-workspace-down = {};
        "Mod+Shift+K".move-window-up-or-to-workspace-up = {};
        "Mod+Shift+L".move-column-right = {};

        "Mod+BracketLeft".consume-or-expel-window-left = {};
        "Mod+BracketRight".consume-or-expel-window-right = {};

        "Mod+Equal".set-column-width = "+5%";
        "Mod+Minus".set-column-width = "-5%";

        "Mod+D".spawn = ["${config.programs.fuzzel.package}/bin/fuzzel"];
        "Mod+M".spawn = ["${../dots/scripts/power_menu}"];
        "Mod+I".spawn = ["${pkgs.bash}/bin/bash" "${../dots/scripts/network_menu}"];
        "Mod+P".spawn = ["${pkgs.pwmenu}/bin/pwmenu" "-l" "fuzzel" "-s" "2"];
        "Mod+B".spawn = ["${pkgs.bzmenu}/bin/bzmenu" "-l" "fuzzel" "-s" "2"];
        "Mod+C".spawn = ["${config.services.clipcat.package}/bin/clipcat-menu"];

        "Mod+S".screenshot = {};

        "Mod+Space".switch-focus-between-floating-and-tiling = {};
        "Mod+Shift+Space".toggle-window-floating = {};

        "XF86AudioRaiseVolume" = {
          _props.allow-when-locked = true;
          spawn = ["wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.05+"];
        };

        "XF86AudioLowerVolume" = {
          _props.allow-when-locked = true;
          spawn = ["wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.05-"];
        };

        "XF86AudioMute" = {
          _props.allow-when-locked = true;
          spawn = ["wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"];
        };

        "XF86AudioMicMute" = {
          _props.allow-when-locked = true;
          spawn = ["wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"];
        };

        "XF86MonBrightnessDown" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.brightnessctl}/bin/brightnessctl" "set" "5%-"];
        };

        "XF86MonBrightnessUp" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.brightnessctl}/bin/brightnessctl" "set" "5%+"];
        };

        "XF86AudioPlay" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.playerctl}/bin/playerctl" "play-pause"];
        };

        "XF86AudioPause" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.playerctl}/bin/playerctl" "play-pause"];
        };

        "XF86AudioNext" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.playerctl}/bin/playerctl" "next"];
        };

        "XF86AudioPrev" = {
          _props.allow-when-locked = true;
          spawn = ["${pkgs.playerctl}/bin/playerctl" "previous"];
        };
      };
    };
  };
}
