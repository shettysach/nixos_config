{pkgs}: {
  base16Scheme = ./palettes/night.yaml;
  image = ./wallpapers/blue_mist.jpg;
  fonts = {
    serif = {
      name = "Lora";
      package = pkgs.lora;
    };
    sansSerif = {
      name = "Work Sans";
      package = pkgs.work-sans;
    };
    monospace = {
      name = "IoskeleyMono Nerd Font Mono";
      package = pkgs.ioskeley-mono.nf;

      # name = "Go Mono Nerd Font";
      # package = pkgs.nerd-fonts.go-mono;
    };
    sizes = {
      terminal = 14;
      popups = 14;
      desktop = 14;
      applications = 13;
    };
  };
  cursor = {
    package = pkgs.bibata-cursors;
    name = "Bibata-Original-Classic";
    size = 23;
  };
  opacity = {
    terminal = 0.85;
    desktop = 0.85;
    applications = 0.85;
    popups = 0.85;
  };
  icons = {
    enable = true;
    package = pkgs.kdePackages.breeze-icons;
    light = "breeze";
    dark = "breeze-dark";
  };
}
