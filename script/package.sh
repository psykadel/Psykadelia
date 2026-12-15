#!/bin/bash
# Package a locally signed build. The archive contains only the app bundle.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/dist/Psykadelia.app"
if [[ "${1:-}" != --built ]]; then ./script/build_and_run.sh --build; fi
codesign --verify --strict --deep "$app"
# Only distribute the expected signed payload. Reject stray files, symbolic
# links and debug paths, including when packaging a prebuilt app.
resources="$app/Contents/Resources"
cmp LICENSE "$resources/LICENSE.txt"
cmp THIRD_PARTY_NOTICES.txt "$resources/THIRD_PARTY_NOTICES.txt"
test -s "$resources/Rust-Library.html"
while IFS= read -r -d '' entry; do
  case "${entry#"$app"/}" in
    Contents/Info.plist|Contents/_CodeSignature/CodeResources|Contents/MacOS/Psykadelia|\
    Contents/Resources/AppIcon.icns|Contents/Resources/LICENSE.txt|\
    Contents/Resources/THIRD_PARTY_NOTICES.txt|Contents/Resources/Rust-Library.html) ;;
    *) echo "Unexpected app bundle entry" >&2; exit 1 ;;
  esac
  if [[ -L "$entry" || ! -f "$entry" ]]; then exit 1; fi
done < <(find "$app" ! -type d -print0)
if LC_ALL=C grep -aEq '/Users/|/private/var/folders/' "$app/Contents/MacOS/Psykadelia"; then
  echo "Build contains local paths. Rebuild before packaging." >&2
  exit 1
fi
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
