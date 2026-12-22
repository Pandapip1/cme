{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      lavapipe = system:
        nixpkgs.legacyPackages.${system}.callPackage ./nix/lavapipe-check.nix {
          src = self;
        };
    in
    {
      packages = nixpkgs.lib.genAttrs systems (system: {
        lavapipe-cargo-deps = (lavapipe system).cargoDeps;
        lavapipe-test-binary = (lavapipe system).testBinary;
      });

      checks = nixpkgs.lib.genAttrs systems (system: {
        lavapipe = (lavapipe system).runtimeCheck;
      });
    };
}
