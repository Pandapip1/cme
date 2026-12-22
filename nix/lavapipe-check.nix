{
  lib,
  libxcb,
  mesa,
  rustPlatform,
  stdenv,
  vulkan-loader,
  src,
}:
let
  testTimeoutSeconds = 5 * 60;
in
rustPlatform.buildRustPackage {
  pname = "stardust-xr-cme-lavapipe-check";
  version = "0.53.0-rc.1";
  inherit src;

  cargoLock = {
    lockFile = "${src}/Cargo.lock";
    outputHashes = {
      "vulkano-0.35.1" = "sha256-ElXCDpy41Qe3m0zIDxUKN8KfW3MCdr3qTI9HgfMaxHw=";
    };
  };

  buildInputs = [ libxcb ];

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    export LD_LIBRARY_PATH=${lib.makeLibraryPath [ vulkan-loader ]}
    export VK_DRIVER_FILES=${mesa}/share/vulkan/icd.d/lvp_icd.${stdenv.hostPlatform.parsed.cpu.name}.json
    timeout ${toString testTimeoutSeconds}s cargo test --locked --test lavapipe
    runHook postCheck
  '';
}
