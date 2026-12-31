#!/bin/bash
# Runs every test on what ./build.sh has built, side by side and without a screen, then draws the pictures in preview/.
# Called by ./build.sh test. TEST_JOBS sets how many run at a time.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C.UTF-8 PYTHONDONTWRITEBYTECODE=1
python=.deps/venv/bin/python
jobs=${TEST_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 8)}
export OUT=${OUT:-dist}

list_jobs() {
  echo "$python tools/preview.py"
  for tier in 5 4 3 2 1; do echo "env TIER=$tier node --test tests/engine.test.mjs"; done
  "$python" tests/test_ui.py list | sed "s#^#$python tests/test_ui.py #"
  echo "node --test tests/game.test.mjs"
  echo "node --test tests/random.test.mjs"
}

# The output of a job goes to a log, and is shown only if it fails.
run_job() {
  local log
  log="$OUT/log/$(echo "$1" | tr -c 'A-Za-z0-9.=_\n' '-').log"
  SECONDS=0
  if $1 > "$log" 2>&1; then
    echo "ok  ${SECONDS}s  ${1#.deps/venv/bin/python }"
  else
    echo "FAILED  $1"
    tail -30 "$log"
    return 1
  fi
}
export -f run_job

rm -rf "$OUT/log"
mkdir -p "$OUT/log"
list_jobs | xargs -P "$jobs" -I{} bash -c 'run_job "$1"' run_job {}
echo "all tests passed: $(list_jobs | wc -l | tr -d " ") jobs"
