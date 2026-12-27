#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
mode="${1:-run}"
if [[ $# -gt 0 ]]; then shift; fi
if [[ $OSTYPE == linux* ]]; then
  # The cloud host is the silent replay harness. Never create a release bundle.
  case "$mode" in
    --build)
      cargo_local build --release --locked --offline --lib
      cargo_local test --release --locked --offline --lib --no-run ;;
    --verify)
      unset TIDE_SHADER_DIR
      cargo_local test --release --locked --offline --lib \
        -- --ignored --exact verification::offscreen_smoke --nocapture ;;
    run)
      WIDTH="${WIDTH:-640}" HEIGHT="${HEIGHT:-360}" ./script/replay.sh cloud stills
      echo "Verification/Loom/cloud-sheet.png" ;;
    *) echo "usage: $0 [run|--build|--verify]" >&2; exit 2 ;;
  esac
  exit
fi
if [[ ! -x "$CARGO_HOME/bin/cargo" ]]; then ./script/bootstrap.sh; fi
version="${PSYKADELIA_VERSION:-}"
if [[ -z "$version" && -e .git ]]; then
  tag="$(git describe --tags --match 'v[0-9]*.[0-9]*.[0-9]*' --exclude '*-*' --exclude '*+*' --abbrev=0 2>/dev/null || true)"
  version="${tag#v}"
fi
if [[ -z "$version" ]]; then
  version="$(cargo_local pkgid --offline --locked -p tide)"
  version="${version##*[@#]}"
fi
[[ "$version" =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]] || { echo "Expected version X.Y.Z" >&2; exit 1; }
app="$PWD/dist/Psykadelia.app"
if [[ "$mode" != --build ]]; then
  # Only close our own running bundle, via the app's normal termination path.
  while read -r pid; do
    if [[ "$(ps -p "$pid" -o comm=)" == "$app/Contents/MacOS/Psykadelia" ]]; then
      kill -TERM "$pid"
      sleep 0.5
    fi
  done < <(pgrep -x Psykadelia || true)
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
# Strip the local object paths from the distributable, keeping the SwiftPM
# executable and dSYM available for debugging.
if [[ "$mode" != --debug ]]; then
  xcrun strip -S "$app/Contents/MacOS/Psykadelia"
fi
touch .tools/linked.a
plist="$app/Contents/Info.plist"
cp Resources/Info.plist "$plist"
plutil -insert CFBundleShortVersionString -string "$version" "$plist"
plutil -insert CFBundleVersion -string "$version" "$plist"
if [[ -e Resources/AppIcon.icns ]]; then cp Resources/AppIcon.icns "$app/Contents/Resources/"; fi
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
cp THIRD_PARTY_NOTICES.txt "$app/Contents/Resources/"
cp "$("$RUSTC" --print sysroot)/share/doc/rust/COPYRIGHT-library.html" "$app/Contents/Resources/Rust-Library.html"
codesign --force --sign - --timestamp=none --entitlements Resources/Psykadelia.entitlements "$app"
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
