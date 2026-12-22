#!/usr/bin/env bash
# QD_MEM_MB=4096
# QD_THREADS=1-4
# QD_EST_MIN=5
# QD_LIMIT_MIN=5
# QD_PAUSE=rerun
set -euo pipefail

stage=${1:?stage is required}
source_kind=${2:?source kind is required}
expected_test_binary=${3:-}
bundle=${CME_LAVAPIPE_BUNDLE:?CME_LAVAPIPE_BUNDLE is required}
runner_root=${CME_LAVAPIPE_RUNNER_ROOT:?CME_LAVAPIPE_RUNNER_ROOT is required}
runner="$runner_root/${QD_JOB:?}.a${QD_ATTEMPT:-0}"

mkdir -p "$runner"
git clone "$bundle" "$runner/source"
cp "$runner/source/nix/edamame-lavapipe-stage.sh" "$runner/stage.sh"
CME_LAVAPIPE_SOURCE="$runner/source" \
  CME_LAVAPIPE_RECORD="$runner/$stage.record" \
  bash "$runner/stage.sh" "$stage" "$source_kind" "$expected_test_binary"
