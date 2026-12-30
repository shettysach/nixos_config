{pkgs}: {
  base16Scheme = ./palettes/night.yaml;
  image = ./wallpapers/gradient.webp;

  fonts = {
    serif = {
      name = "Geist Serif Square";
      package = pkgs.geist-font;
    };

    sansSerif = {
      name = "Geist";
      package = pkgs.geist-font;
    };

    monospace = {
      name = "IoskeleyMono Nerd Font Mono";
      package = pkgs.ioskeley-mono.nf;
    };

    sizes = {
      terminal = 14;
      popups = 14;
      desktop = 14;
      applications = 13;
    };
  };

  opacity = let
    value = 0.9;
  in {
    terminal = value;
    desktop = value;
    applications = value;
    popups = value;
  };

  cursor = {
    package = pkgs.bibata-cursors;
    name = "Bibata-Original-Classic";
    size = 23;
  };

  icons = {
    enable = true;
    package = pkgs.kdePackages.breeze-icons;
    light = "breeze";
    dark = "breeze-dark";
  };
}
