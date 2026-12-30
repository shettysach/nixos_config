{
  description = "Development shell for the NixOS configuration";

  inputs.nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  inputs.nib.url = "github:manic-systems/nib";

  outputs = {nixpkgs, nib, ...}: let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };
  in {
    devShells.${system}.default = pkgs.mkShell {
      buildInputs = [nib.packages.${system}.default];
    };
  };
}
