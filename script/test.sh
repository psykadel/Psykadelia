#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
# Extended suites are silent and serial. Always measure the embedded release
# shaders, even if the caller has been doing interactive shader experiments.
unset TIDE_SHADER_DIR
suite() {
  cargo_local test --release --locked --offline --lib \
    -- --ignored --nocapture --test-threads=1 "$@"
}
case "${1:-}" in
  --music)
    suite rhythm::lab:: harmony::tests:: vocalise::tests:: long_memory \
      afterimage_track afterimage_dynamics song_phrases composition:: \
      arrangement_lab tempo_changes studio::listening:: layered_attacks attack_support
    exit ;;
  --graphics)
    suite first_light live_atlas onset_pixels clock_seams event_to_frame \
      background_compilation cancel_startup musical_reach instrument_response instrument_pitch \
      instrument_geometry sculpture_projection currents_follow_only_submitted_frames stereo_wave_overlay
    exit ;;
  --cost|--pairs)
    export COST_SOURCE=1 COST_PAIRS=0 COUNT="${COUNT:-80}"
    if [[ "$1" == --pairs ]]; then export COST_PAIRS=1; fi
    suite scene_cost
    exit ;;
  --expression)
    suite response::equal_energy
    exit ;;
  --transitions)
    suite transition_endpoints special_handoffs stereo_lighting room_lighting
    exit ;;
  --motion)
    suite subpixel_walk instrument_motion special_motion special_highlights
    exit ;;
  --layout)
    if [[ $OSTYPE == linux* ]]; then echo "Control layout tests require macOS." >&2; exit 2; fi
    mkdir -p .tools
    xcrun swiftc -swift-version 5 -parse-as-library -framework AppKit -framework QuartzCore \
      Sources/Psykadelia/Controls.swift Sources/Psykadelia/Overture.swift Tests/ControlLayout.swift \
      -o .tools/control-layout-test
    .tools/control-layout-test
    exit ;;
  "") ;;
  *) echo "usage: $0 [--music|--graphics|--expression|--cost|--pairs|--transitions|--motion|--layout]" >&2; exit 2 ;;
esac
cargo_local test --release --locked --offline --lib
if [[ $OSTYPE == linux* ]]; then exit 0; fi
cargo_local build --release --locked --offline
xcrun clang -O2 -I Sources/Bridge/include Sources/Bridge/Audio.c Tests/AudioBridge.c \
    engine/target/release/libtide.a -framework CoreAudio -framework Metal \
    -framework QuartzCore -framework IOKit -framework AppKit -framework CoreGraphics \
    -framework Security -framework SystemConfiguration \
    -o .tools/bridge-test
.tools/bridge-test
