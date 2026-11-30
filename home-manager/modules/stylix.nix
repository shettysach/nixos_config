{pkgs, ...}: {
  fonts.fontconfig.enable = true;

  stylix = {
    enable = true;
    autoEnable = true;
    polarity = "dark";

    inherit (import ../../theme.nix {inherit pkgs;}) base16Scheme image fonts cursor opacity icons;

    targets = {
      waybar = {
        addCss = true;
      };

      qt.enable = true;
      gtk.enable = true;
      rofi.enable = false;

      dank-calendar.enable = true;
      fzf.enable = false;
      neovim.enable = false;
      helix.enable = false;
      zed.enable = false;
      spotify-player.enable = false;
    };
  };
}
