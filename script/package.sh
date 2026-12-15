#!/bin/bash
# Package a locally signed build. The archive contains only the app bundle.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/dist/Psykadelia.app"
if [[ "${1:-}" != --built ]]; then ./script/build_and_run.sh --build; fi
codesign --verify --strict --deep "$app"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
file="Psykadelia-v${version}-arm64.zip"
mkdir -p .tools
work="$(mktemp -d "$PWD/.tools/package.XXXXXX")"
ditto -c -k --norsrc --keepParent "$app" "$work/$file"
unzip -tq "$work/$file"
ditto -x -k "$work/$file" "$work/extracted"
codesign --verify --strict --deep --verbose "$work/extracted/Psykadelia.app"
cmp "$app/Contents/MacOS/Psykadelia" "$work/extracted/Psykadelia.app/Contents/MacOS/Psykadelia"
mv "$work/$file" "$PWD/dist/$file"
shasum -a 256 "dist/$file"
