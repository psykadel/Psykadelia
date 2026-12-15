#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
mode="${1:-run}"
if [[ $# -gt 0 ]]; then shift; fi
if [[ ! -x "$CARGO_HOME/bin/cargo" ]]; then ./script/bootstrap.sh; fi
app="$PWD/dist/Psykadelia.app"
if [[ "$mode" != --build ]]; then
  # Only close our own running bundle, via the app's normal termination path.
  if pgrep -f "^$app/Contents/MacOS/Psykadelia( |$)" >/dev/null; then
    pkill -TERM -f "^$app/Contents/MacOS/Psykadelia( |$)"
    sleep 0.5
  fi
fi
cargo_local build --release --locked --offline
# Tell SwiftPM to relink even for an engine-only rebuild.
lib="$PWD/engine/target/release/libtide.a"
if [[ ! -f .tools/linked.a || "$lib" -nt .tools/linked.a ]]; then
  touch Sources/Psykadelia/main.swift
fi
swift build -c release
bin="$(swift build -c release --show-bin-path)/Psykadelia"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$bin" "$app/Contents/MacOS/Psykadelia"
touch .tools/linked.a
cp Resources/Info.plist "$app/Contents/"
if [[ -e Resources/AppIcon.icns ]]; then cp Resources/AppIcon.icns "$app/Contents/Resources/"; fi
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
echo "$app"
case "$mode" in
  --build) ;;
  run|--verify)
    /usr/bin/open -n "$app" --args "$@"
    if [[ "$mode" = --verify ]]; then sleep 2; pgrep -x Psykadelia; fi ;;
  --debug) lldb -- "$app/Contents/MacOS/Psykadelia" ;;
  *) echo "usage: $0 [run|--build|--verify|--debug] [app options]" >&2; exit 2 ;;
esac
