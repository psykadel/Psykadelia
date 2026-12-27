#!/bin/bash
# Read back synthetic GPU frames in a separate run. Benchmark with soak.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
unset TIDE_SHADER_DIR
name="${1:-preview}"
mode="${2:-stills}"
[[ "$name" =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
export WIDTH="${WIDTH:-1920}" HEIGHT="${HEIGHT:-1080}"
command -v ffmpeg >/dev/null || { echo "FFmpeg is needed to export previews." >&2; exit 1; }
output=Verification/Loom
mkdir -p "$PWD/.tools/studio" "$output"
# Never mix frames from two runs, even if the title is reused.
REPLAY_DIR="$(mktemp -d "$PWD/.tools/studio/$name.XXXXXX")"
export REPLAY_DIR
echo "Synthetic output in $REPLAY_DIR"
run() {
  cargo_local test --release --offline --locked verification::studio::replay -- --ignored --nocapture
}
case "$mode" in
  gallery)
    # Fixed order, one frame from each world, with the same live analysis
    # that drives the Heliotrope preview. No test overrides enter the app.
    export SCORE=2 GALLERY_STILLS=1 BRIDGE=0 EDITION=0
    run
    frames=("$REPLAY_DIR"/*.bgra)
    rows=$(( (${#frames[@]} + 5) / 6 ))
    cat "${frames[@]}" | ffmpeg -nostdin -v error -y -f rawvideo -pixel_format bgra \
      -video_size "${WIDTH}x${HEIGHT}" -i - \
      -vf "scale=408:-2:flags=lanczos,tile=6x${rows}:padding=5:color=0x080715" \
      -frames:v 1 -q:v 2 "$output/$name.jpg"
    if [[ "$name" == gallery && "${UPDATE_SCREENSHOTS:-0}" == 1 ]]; then
      mkdir -p docs
      cp "$output/$name.jpg" docs/gallery.jpg
      # Canticle, Karst, Theia and Velodrome from the gallery run.
      cat "${frames[14]}" "${frames[162]}" "${frames[207]}" "${frames[232]}" |
        ffmpeg -nostdin -v error -y -f rawvideo -pixel_format bgra \
          -video_size "${WIDTH}x${HEIGHT}" -i - \
          -vf 'scale=800:-2:flags=lanczos,tile=2x2:padding=6:color=0x080715' \
          -frames:v 1 -q:v 2 docs/screenshots.jpg
    fi
    echo "$output/$name.jpg"
    ;;
  stills)
    run
    for file in "$REPLAY_DIR"/*.bgra; do
      ffmpeg -nostdin -y -v error -f rawvideo -pixel_format bgra -video_size "${WIDTH}x${HEIGHT}" -i "$file" -frames:v 1 "${file%.bgra}.png"
    done
    ffmpeg -nostdin -y -v error -pattern_type glob -i "$REPLAY_DIR/*.png" -vf 'scale=540:-2:flags=lanczos,tile=3x4:padding=4:color=0x101018' -frames:v 1 "$output/$name-sheet.png"
    ;;
  movie)
    if [[ "${SCORE:-0}" != 0 ]]; then
      # The test renderer knows the full duration of each composition.
      export START_FRAME="${START_FRAME:-0}"
    else
      export START_FRAME="${START_FRAME:-210}" END_FRAME="${END_FRAME:-2010}"
    fi
    export MOVIE_PIPE="$REPLAY_DIR/movie-$$.pipe"
    mkfifo "$MOVIE_PIPE"
    trap 'unlink "$MOVIE_PIPE" 2>/dev/null || true' EXIT
    ffmpeg -nostdin -y -v error -f rawvideo -pixel_format bgra -video_size "${WIDTH}x${HEIGHT}" -framerate 60 -i "$MOVIE_PIPE" \
      -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
      -an -c:v libx264 -threads 5 -preset "${PRESET:-fast}" -crf "${CRF:-16}" -movflags +faststart "$REPLAY_DIR/out.mp4" &
    pid=$!
    if ! run; then kill "$pid" 2>/dev/null || true; exit 1; fi
    wait "$pid"
    if [[ "${SCORE:-0}" != 0 ]]; then
      ffmpeg -nostdin -v error -y -i "$REPLAY_DIR/out.mp4" -f f32le -ar 48000 -ac 2 -i "$REPLAY_DIR/score.f32" \
        -f ffmetadata -i "$REPLAY_DIR/chapters.ffmeta" -map 0:v -map 1:a -map_chapters 2 \
        -metadata title="$name" -metadata album="Psykadelia" -c:v copy -c:a aac -b:a 224k \
        -movflags +faststart "$REPLAY_DIR/ready.mp4"
      mv "$REPLAY_DIR/ready.mp4" "$output/$name.mp4"
    else
      mv "$REPLAY_DIR/out.mp4" "$output/$name.mp4"
    fi
    ;;
  *) echo "usage: $0 name [stills|movie|gallery]" >&2; exit 2 ;;
esac
