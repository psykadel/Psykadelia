#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
cargo_local test --release --locked --offline --lib
cargo_local build --release --locked --offline
xcrun clang -O2 -I Sources/Bridge/include Sources/Bridge/Audio.c Tests/AudioBridge.c \
    engine/target/release/libtide.a -framework CoreAudio -framework Metal \
    -framework QuartzCore -framework IOKit -framework AppKit -framework CoreGraphics \
    -o .tools/bridge-test
.tools/bridge-test
