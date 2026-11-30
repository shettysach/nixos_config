{pkgs, ...}: {
  stylix = {
    enable = true;
    autoEnable = true;
    polarity = "dark";
    inherit (import ../../theme.nix {inherit pkgs;}) base16Scheme fonts cursor opacity icons;
    targets = {
      qt.enable = true;
      gtk.enable = true;
      chromium.enable = false;
    };
  };
}
