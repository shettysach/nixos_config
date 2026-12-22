{
  lib,
  pkgs,
  # pkgs-stable,
  llmAgents,
  helium,
  cohle,
  ...
}: {
  nixpkgs.config.allowUnfree = true;

  imports = [./modules/mod.nix];

  home = {
    username = "sword";
    homeDirectory = "/home/sword";
    stateVersion = "26.11";
    pointerCursor.enable = true;
  };

  programs = {
    git.enable = true;

    gh = {
      enable = true;
      gitCredentialHelper.enable = true;
      settings = {
        git_protocol = "https";
        editor = "nvim";
      };
    };

    codex = {
      enable = true;
      package = llmAgents.codex;
    };

    pi-coding-agent = {
      enable = true;
      package = llmAgents.pi;
    };
  };

  home.packages = lib.attrValues {
    # GUI

    inherit helium;
    inherit (pkgs) firefox;

    inherit (llmAgents) chatgpt herdr-app herdr-core;

    inherit (pkgs) spotifast rustdesk-flutter;
    inherit (pkgs) evtest;
    inherit (pkgs) tokei;

    inherit cohle;
  };
}
