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
record="$runner/$stage.record"
job_timeout_seconds=$((5 * 60))
runner_commit=5dd215de81910cbd71e93b971b257e415dc3349a
runner_tree=eecf0913b59f48b74cbda0d14243fa80447a1ad6
job_started=$SECONDS

mkdir -p "$runner"
git clone "$bundle" "$runner/source"
cd "$runner/source"
git switch --detach "$runner_commit"
test "$(git rev-parse HEAD)" = "$runner_commit"
test "$(git write-tree)" = "$runner_tree"
printf 'runner_commit=%s\nrunner_tree=%s\n' "$runner_commit" "$runner_tree" > "$record"
cp nix/edamame-lavapipe-stage.sh "$runner/stage.sh"
CME_LAVAPIPE_SOURCE="$runner/source" \
  CME_LAVAPIPE_RECORD="$record" \
  bash "$runner/stage.sh" "$stage" "$source_kind" "$expected_test_binary"
job_elapsed=$((SECONDS - job_started))
test "$job_elapsed" -le "$job_timeout_seconds"
printf 'whole_job_elapsed_seconds=%s\n' "$job_elapsed" | tee -a "$record"
