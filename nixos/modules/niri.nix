{pkgs, ...}: {
  programs.niri = {
    enable = true;
    package = pkgs.niri;
  };

  services.gnome.gnome-keyring.enable = true;

  programs.dux-calendar = {
    enable = true;
    systemd.enable = true;
  };
}
