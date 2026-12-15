#!/bin/bash
# Read back synthetic GPU frames in a separate run. Benchmark with soak.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
name="${1:-preview}"
mode="${2:-stills}"
[[ "$name" =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
export WIDTH="${WIDTH:-1920}" HEIGHT="${HEIGHT:-1080}"
command -v ffmpeg >/dev/null || { echo "FFmpeg is needed to export previews." >&2; exit 1; }
mkdir -p "$PWD/.tools/studio" Verification/Upgrade
# Never mix frames from two runs, even if the title is reused.
REPLAY_DIR="$(mktemp -d "$PWD/.tools/studio/$name.XXXXXX")"
export REPLAY_DIR
echo "Synthetic output in $REPLAY_DIR"
run() {
  "$CARGO_HOME/bin/cargo" test --release --manifest-path engine/Cargo.toml --offline --locked verification::studio::replay -- --ignored --nocapture
}
case "$mode" in
  stills)
    run
    for file in "$REPLAY_DIR"/*.bgra; do
      ffmpeg -nostdin -y -v error -f rawvideo -pixel_format bgra -video_size "${WIDTH}x${HEIGHT}" -i "$file" -frames:v 1 "${file%.bgra}.png"
    done
    ffmpeg -nostdin -y -v error -pattern_type glob -i "$REPLAY_DIR/*.png" -vf 'scale=540:-2:flags=lanczos,tile=3x4:padding=4:color=0x101018' -frames:v 1 "Verification/Upgrade/$name-sheet.png"
    ;;
  movie)
    export START_FRAME="${START_FRAME:-210}" END_FRAME="${END_FRAME:-2010}"
    export MOVIE_PIPE="$REPLAY_DIR/movie-$$.pipe"
    mkfifo "$MOVIE_PIPE"
    trap 'unlink "$MOVIE_PIPE" 2>/dev/null || true' EXIT
    ffmpeg -nostdin -y -v error -f rawvideo -pixel_format bgra -video_size "${WIDTH}x${HEIGHT}" -framerate 60 -i "$MOVIE_PIPE" \
      -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
      -an -c:v libx264 -threads 5 -preset "${PRESET:-fast}" -crf "${CRF:-16}" -movflags +faststart "$REPLAY_DIR/out.mp4" &
    pid=$!
    if ! run; then kill "$pid" 2>/dev/null || true; exit 1; fi
    wait "$pid"
    mv "$REPLAY_DIR/out.mp4" "Verification/Upgrade/$name.mp4"
    ;;
  *) exit 2 ;;
esac
