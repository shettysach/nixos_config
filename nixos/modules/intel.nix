{pkgs, ...}: {
  # Enable OpenGL
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  };

  hardware.graphics.extraPackages = [
    pkgs.intel-media-driver
    pkgs.intel-vaapi-driver
  ];

  # The laptop's display uses i915. Nouveau can hang while probing the discrete GPU.
  boot.blacklistedKernelModules = ["nouveau"];
  boot.kernelParams = ["i915.enable_guc=2"];
}
