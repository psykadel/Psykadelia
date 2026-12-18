# macOS Universal

Build on Apple silicon. Use `Psykadelia-vX.Y.Z-macOS-Universal.dmg`. Test-launch on Apple silicon and verify Intel statically. Rosetta and an Intel launch are unnecessary.

## Build the Universal app

- Use clean exports of the pinned SHA for each architecture. Run `./script/bootstrap.sh` in each export before offline builds. In the native export run `./script/test.sh` and the music, graphics, layout, expression, transitions and motion suites with silent synthetic inputs.
- The current `script/package.sh` only makes an arm64 ZIP. Use the pinned project-local Rust toolchain from `script/env.sh`. Add the `x86_64-apple-darwin` target to the isolated build if needed. Build locked release libraries for each architecture. SwiftPM links `engine/target/release/libtide.a`, so place the matching library there in each export before building Swift and the C bridge. For Intel use `swift build -c release --triple x86_64-apple-macosx14.2`, adjusting the minimum OS if it changes.
- Strip debug paths, merge the executables with `lipo -create`, and set the bundle short version to `X.Y.Z`. Include the icon, license, third-party notices and Rust library notices as in `script/build_and_run.sh`. Check every Mach-O for arm64 and x86_64 with `lipo -archs` and inspect linked libraries for both architectures.

## Sign and package

- **Public and private releases** — Prefer Developer ID signing with hardened runtime and notarization when configured. Preserve the app entitlements. Verify the stapled ticket and Gatekeeper acceptance before reporting a notarized build.
- **Local signing** — When Developer ID signing or notarization is unavailable, continue without prompting. In the native export, set `app` to the assembled Universal app's absolute path and run `codesign --force --options runtime --sign - --timestamp=none --entitlements Resources/Psykadelia.entitlements "$app"` before packaging. Never use this fallback to bypass a signature integrity failure or a rejected notarization submission.
- **Gatekeeper** — For locally signed builds, continue if Gatekeeper rejects the app or image solely because it lacks Developer ID signing or notarization. Report the result and include the warning below. Never weaken system security settings.
- In a fresh packaging folder, place the signed app at `stage/Psykadelia.app`. Set `scripts` to the absolute path of this skill's `scripts` directory. Generate the [installer artwork](../scripts/InstallArt.swift) with `swift "$scripts/InstallArt.swift"`. Use the [Finder layout](../scripts/dmg_settings.py) with `python3 -m dmgbuild -s "$scripts/dmg_settings.py" Psykadelia "$dmg"`, using an isolated installation of dmgbuild. Preserve the Applications symlink. Avoid Finder changes to the signed app's extended attributes.
- Run `hdiutil verify`, mount read-only and check the layout, Applications link, version, bundled resources and privacy. Exclude recordings, credentials, device details, debug files and personal paths. Verify the mounted and copied app with `codesign --verify --deep --strict --all-architectures` and assess Gatekeeper on the app and image. Signature-integrity failures, tampering, malware or unexplained rejections always block release.
- Copy to a clean test Applications folder, unmount and launch through macOS Launch Services with `--synthetic --diagnostics --fullscreen`. Confirm active rendering and audio responsiveness. Check the native audio bridge with a controlled fixture. Record the final tested DMG's byte size and SHA-256.

For a reused DMG, perform the image, signing and privacy checks first. Defer the test launch until `--reuse ID` verifies the download. Pass `--notarized` to every verifier call only after confirming Developer ID signing and notarization. Omit the flag for all locally signed builds.

## Release notes

Include the installation instruction, actual Gatekeeper result and launch-tested architecture. Include the second bullet verbatim for every locally signed build.

- **macOS** — Open the Universal `.dmg` and drag Psykadelia into Applications.
- **macOS security** — This app is signed locally and has not been notarized by Apple. Gatekeeper may block it from opening.

## Install after publication or reuse verification

Only after verification succeeds, set `dmg` to that image and `tag` to its verified tag. Confirm the SHA-256 still matches. From the project root run the [local installer](../scripts/InstallApp.swift) on the read-only mount. Never substitute a development build or disable macOS security checks.

```sh
(
  set -eu
  mountpoint=$(mktemp -d)
  hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$mountpoint" "$dmg"
  trap 'hdiutil detach "$mountpoint" && rmdir "$mountpoint"' EXIT
  swift .agents/skills/kbb-go/scripts/InstallApp.swift "$mountpoint/Psykadelia.app" "$tag"
)
```

The installer leaves an identical copy alone, refuses downgrades and unrelated bundles, and checks the staged copy before swapping it into place. It requests a normal quit and reopens the app only if that copy was running. It rolls back a failed installation check. Never force-quit or delete the installed app to work around a failure.
