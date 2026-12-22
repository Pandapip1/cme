{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
    in
    {
      checks = nixpkgs.lib.genAttrs systems (system: {
        lavapipe = nixpkgs.legacyPackages.${system}.callPackage ./nix/lavapipe-check.nix {
          src = self;
        };
      });
    };
}
