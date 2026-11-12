{pkgs, ...}: {
  networking = {
    hostName = "nixos";
    firewall.enable = true;

    networkmanager = {
      enable = true;
      plugins = [pkgs.networkmanager-openconnect];
    };
  };

  environment.systemPackages = [pkgs.networkmanagerapplet];

  # ports 1714 to 1764
  programs.kdeconnect.enable = true;

  services.tailscale.enable = true;
}
