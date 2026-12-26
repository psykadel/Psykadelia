#!/bin/bash
# Unattended, silent, offscreen rendering exercise. No screen or tap required.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
unset TIDE_SHADER_DIR
export SECONDS_TO_RUN="${1:-900}"
mkdir -p .tools
export FRAME_PATH="$PWD/.tools/soak.bgra"
cargo_local test --release --locked --offline --no-run
binary=$(cargo_local test --release --locked --offline --no-run --message-format=json | /usr/bin/python3 -c 'import json,sys; print(next(j["executable"] for j in list(map(json.loads,sys.stdin)) if j.get("executable")))')
size=2880x1864
if [[ "${RETINA:-0}" == 1 ]]; then size=3420x2146; fi
backend=Metal
if [[ $OSTYPE == linux* ]]; then
  backend=Vulkan
  size=640x360
fi
echo "Synthetic $backend $size BGRA, 48 kHz stereo, $SECONDS_TO_RUN seconds"
date -u
"$binary" verification::metal --ignored --nocapture &
pid=$!
while kill -0 "$pid" 2>/dev/null; do
  ps -p "$pid" -o etime=,rss=,pcpu= | awk '{print "wall=" $1, "rss_KiB=" $2, "cpu=" $3}' || true
  for ((j=0; j<30; j++)); do
    sleep 1
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
  done
done
wait "$pid"
date -u
