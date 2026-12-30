{
  lib,
  pkgs,
  # pkgs-stable,
  ...
}: {
  nixpkgs.config.allowUnfree = true;

  programs.nix-ld.enable = true;

  environment.systemPackages = lib.attrValues {
    inherit
      (pkgs)
      # -- Dev --
      git
      git-lfs
      difftastic
      # -- TUI / CLI utils --
      microfetch
      ripgrep
      lsr
      fd
      file
      jq
      dua
      zip
      unzip
      killall
      playerctl
      libnotify
      pavucontrol
      # --
      # Dell
      dell-command-configure
      libsmbios
      openconnect
      ;
  };

  fonts.packages = lib.attrValues {
    inherit (pkgs) lora work-sans;
    inherit (pkgs.nerd-fonts) go-mono;
    inherit (pkgs.ioskeley-mono) term-nf nf;
  };
}
