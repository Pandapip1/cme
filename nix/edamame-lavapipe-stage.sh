#!/usr/bin/env bash
set -euo pipefail

stage=${1:?stage is required}
source_kind=${2:?source kind is required}
expected_test_binary=${3:-}
source_dir=${CME_LAVAPIPE_SOURCE:?CME_LAVAPIPE_SOURCE is required}
record=${CME_LAVAPIPE_RECORD:?CME_LAVAPIPE_RECORD is required}
stage_timeout_seconds=$((5 * 60))

fixed_commit=b7708d991563b14463d212f033f290e98b4851cd
fixed_tree=aa229ffbd4eb44c385f645fd841ee54c74d828df
parent_base=0ba570eab3371ff85b3db1a80855618a6be980be
parent_tree=4285420145928096c5b86b1a7fc1c7bdac6078ce
parent_harness_commits=(
  ec5046f441416a27482f01aaae4f836c26fa2f28
  8235f179a15f345c4373cac33c726b7e6085e240
  5cafbf0d39e6339522789ae40a38a370ed11bb62
  b7708d991563b14463d212f033f290e98b4851cd
)

mkdir -p "$(dirname "$record")"
stage_started=$SECONDS

record_value() {
  printf '%s=%s\n' "$1" "$2" | tee -a "$record"
}

prepare_source() {
  cd "$source_dir"
  case "$source_kind" in
    fixed)
      git switch --detach "$fixed_commit"
      expected_commit=$fixed_commit
      expected_tree=$fixed_tree
      ;;
    parent)
      git switch --detach "$parent_base"
      for commit in "${parent_harness_commits[@]}"; do
        git diff-tree --no-commit-id --binary -p "$commit" | git apply --index
      done
      expected_commit=$parent_base
      expected_tree=$parent_tree
      ;;
    *)
      echo "unknown source kind: $source_kind" >&2
      exit 2
      ;;
  esac

  source_commit=$(git rev-parse HEAD)
  source_tree=$(git write-tree)
  test "$source_commit" = "$expected_commit"
  test "$source_tree" = "$expected_tree"
  record_value source_commit "$source_commit"
  record_value source_tree "$source_tree"
}

target_for_stage() {
  case "$stage" in
    cargo-deps) echo '.#packages.x86_64-linux.lavapipe-cargo-deps' ;;
    test-binary) echo '.#packages.x86_64-linux.lavapipe-test-binary' ;;
    runtime) echo '.#checks.x86_64-linux.lavapipe' ;;
    *)
      echo "unknown stage: $stage" >&2
      exit 2
      ;;
  esac
}

prepare_source
target=$(target_for_stage)

if test "$stage" = runtime; then
  test -n "$expected_test_binary"
  actual_test_binary=$(nix eval --raw '.#packages.x86_64-linux.lavapipe-test-binary.outPath')
  test "$actual_test_binary" = "$expected_test_binary"
  test -x "$expected_test_binary/libexec/lavapipe"
  record_value test_binary "$expected_test_binary"
fi

derivation=$(nix eval --raw "$target.drvPath")
record_value derivation "$derivation"

elapsed_before_build=$((SECONDS - stage_started))
remaining_seconds=$((stage_timeout_seconds - elapsed_before_build))
test "$remaining_seconds" -gt 0
output=$(timeout "$remaining_seconds" nix build --no-link --print-out-paths "$target")
stage_elapsed=$((SECONDS - stage_started))
test "$stage_elapsed" -le "$stage_timeout_seconds"
record_value elapsed_seconds "$stage_elapsed"
record_value output "$output"
record_value output_derivation "$(nix path-info --derivation "$output")"

if test "$stage" = runtime; then
  nix-store -qR "$output" | grep -Fx "$expected_test_binary"
fi
