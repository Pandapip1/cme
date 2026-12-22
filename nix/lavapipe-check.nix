{
  lib,
  libxcb,
  jq,
  mesa,
  runCommand,
  rustPlatform,
  stdenv,
  vulkan-loader,
  src,
}:
let
  testTimeoutSeconds = 5 * 60;
  cargoDeps = rustPlatform.importCargoLock {
    lockFile = "${src}/Cargo.lock";
    outputHashes = {
      "vulkano-0.35.1" = "sha256-ElXCDpy41Qe3m0zIDxUKN8KfW3MCdr3qTI9HgfMaxHw=";
    };
  };
  testBinary = rustPlatform.buildRustPackage {
    pname = "stardust-xr-cme-lavapipe-test";
    version = "0.53.0-rc.1";
    inherit src cargoDeps;

    buildInputs = [ libxcb ];
    nativeBuildInputs = [ jq ];
    doCheck = false;

    buildPhase = ''
      runHook preBuild
      set -o pipefail
      cargo test --locked --test lavapipe --no-run --message-format=json | tee cargo-test.json
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mapfile -t testBinaries < <(jq -r '
        select(
          .reason == "compiler-artifact"
          and .target.name == "lavapipe"
          and .executable != null
        )
        | .executable
      ' cargo-test.json)
      test "''${#testBinaries[@]}" -eq 1
      install -Dm755 "''${testBinaries[0]}" "$out/libexec/lavapipe"
      runHook postInstall
    '';
  };
in
{
  inherit cargoDeps testBinary;

  runtimeCheck = runCommand "stardust-xr-cme-lavapipe-runtime-check" { } ''
    export LD_LIBRARY_PATH=${lib.makeLibraryPath [ libxcb vulkan-loader ]}
    export VK_DRIVER_FILES=${mesa}/share/vulkan/icd.d/lvp_icd.${stdenv.hostPlatform.parsed.cpu.name}.json
    timeout ${toString testTimeoutSeconds}s ${testBinary}/libexec/lavapipe
    touch $out
  '';
}
