_: {
  services = {
    # Display Manager - Using SDDM for KDE
    displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };

    desktopManager.plasma6.enable = true;
  };
}
