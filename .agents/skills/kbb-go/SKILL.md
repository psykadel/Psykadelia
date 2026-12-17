---
name: kbb-go
description: Build, test and publish Psykadelia’s stable macOS Universal DMG on GitHub and update the local app in Applications. Use when asked to ship Psykadelia or run its release workflow.
---

# Go

An explicit `$kbb-go` release invocation or direct publish request authorizes this release's tag, draft, upload and publication in `psykadel/Psykadelia` and installation of the verified latest stable release at `/Applications/Psykadelia.app`. Creating, editing, reviewing or previewing the skill authorizes neither publication nor installation. Leave source commits, branch pushes, repository visibility and CI settings alone unless separately requested.

Ship **macOS only**. Publish one self-contained `Psykadelia-vX.Y.Z-macOS-Universal.dmg`. Skip Windows entirely. Test-launch on Apple silicon. Verify the Intel slice statically, with no Intel launch or Rosetta installation required.

## Choose the version

1. Read `AGENTS.md`. Check the remote, GitHub permissions, visibility and local status. Fetch `origin/main`, pin its full SHA and identify any excluded local work.
2. Review `gh api --hostname github.com --paginate repos/psykadel/Psykadelia/releases` and `git ls-remote --tags origin`. Compare the latest stable release with the numerically highest stable SemVer. Check drafts and prereleases for collisions. Inspect commits and the actual diff since the applicable stable tag. Resolve unclear scope or conflicting histories before shipping.
3. Bump MAJOR for breaking changes, MINOR for compatible features or PATCH for compatible fixes. Use the highest applicable bump and reset lower fields to zero. For a first release, reconcile product history, `Resources/Info.plist` and `engine/Cargo.toml`.
4. Use `vX.Y.Z` for both tag and title. Never move an existing tag. If this SHA already has a stable release or nothing releasable changed, skip building and publishing. Continue to [Update Applications](#update-applications) with the existing latest stable release. If none exists, report that and leave Applications unchanged.

## Build the Universal app

- Use clean exports of the pinned SHA for each architecture. Run `./script/test.sh` and the music, graphics, layout, expression, transitions and motion suites with silent synthetic inputs.
- The current `script/package.sh` only makes an arm64 ZIP. Use the pinned project-local Rust toolchain from `script/env.sh`. Add the `x86_64-apple-darwin` target to the isolated build if needed. Build locked release libraries for each architecture. SwiftPM links `engine/target/release/libtide.a`, so place the matching library there in each export before building Swift and the C bridge. For Intel use `swift build -c release --triple x86_64-apple-macosx14.2`, adjusting the minimum OS if it changes.
- Strip debug paths, merge the executables with `lipo -create`, and set the bundle short version to `X.Y.Z`. Include the icon, license, third-party notices and Rust library notices as in `script/build_and_run.sh`. Check every Mach-O for arm64 and x86_64 with `lipo -archs` and inspect linked libraries for both architectures.

## Sign and package

- **Private repository** — Local ad hoc signing is approved. Use `codesign --force --options runtime --sign - --timestamp=none` on the assembled app. Continue without another prompt when Gatekeeper rejects only the expected lack of Developer ID or notarization. Include the warning below. Never weaken system security settings.
- **Public distribution** — Require Developer ID signing, hardened runtime, notarization, stapled ticket validation and successful Gatekeeper assessment. Never upload a locally signed build to a public repository. Stop if visibility cannot be established.
- In a fresh packaging folder, place the signed app at `stage/Psykadelia.app`. Set `scripts` to the absolute path of this skill's `scripts` directory. Generate the [installer artwork](scripts/InstallArt.swift) with `swift "$scripts/InstallArt.swift"`. Use the [Finder layout](scripts/dmg_settings.py) with `python3 -m dmgbuild -s "$scripts/dmg_settings.py" Psykadelia "$dmg"`, using an isolated installation of dmgbuild. Preserve the Applications symlink. Avoid Finder changes to the signed app's extended attributes.
- Run `hdiutil verify`, mount read-only and check the layout, Applications link, version, bundled resources and privacy. Exclude recordings, credentials, device details, debug files and personal paths. Verify the mounted and copied app with `codesign --verify --deep --strict --all-architectures` and assess Gatekeeper on the app and image. Signature-integrity failures, tampering, malware or unexplained rejections always block release.
- Copy to a clean test Applications folder, unmount and launch through macOS Launch Services with `--synthetic --diagnostics --fullscreen`. Confirm active rendering and audio responsiveness. Check the native audio bridge with a controlled fixture. Record the final tested DMG's byte size and SHA-256.

## User-facing notes

Write concise Markdown about actual changes. Omit empty sections and internal chores. Lead with **Breaking changes** and migration instructions when applicable. Include the private warning verbatim for local signing, add the actual Gatekeeper result and state which architecture was launch-tested. Omit the warning for notarized builds.

```markdown
## What's New
One short summary of the improvements.

### Added
- New capabilities.

### Changed
- Changes people will notice.

### Fixed
- Problems resolved.

### Installation
- **macOS:** Open the Universal `.dmg` and drag Psykadelia into Applications.
- **Private build:** This app is signed locally and has not been notarized by Apple. Gatekeeper may block it from opening.
```

## Publish and verify

Confirm authorization, passing checks under the signing policy above and an unused tag. Set `tag`, `sha`, `out` and `notes` to the selected tag, full SHA, tested DMG directory and Markdown file. Run each step from the project root and stop on failure. Only for a verified Developer ID signed and notarized build, append `--notarized` to every [verifier](scripts/verify_release.py) command.

```sh
repo=psykadel/Psykadelia
verify=.agents/skills/kbb-go/scripts/verify_release.py
dmg="$out/Psykadelia-$tag-macOS-Universal.dmg"
python3 "$verify" "$tag" "$sha" "$out" --preflight
gh release create "$tag" "$dmg" --repo "github.com/$repo" --target "$sha" --title "$tag" --notes-file "$notes" --draft
id=$(gh release view "$tag" --repo "github.com/$repo" --json databaseId --jq .databaseId)
python3 "$verify" "$tag" "$sha" "$out" --draft "$id"
```

Review the draft notes, compare the downloaded hash with the tested hash, and ensure any newly created tag resolves to the pinned SHA. Reconfirm visibility and unchanged main immediately before publishing.

```sh
python3 "$verify" "$tag" "$sha" "$out" --preflight
gh api --hostname github.com --method PATCH "repos/$repo/releases/$id" -F draft=false -F prerelease=false -f make_latest=true --silent
python3 "$verify" "$tag" "$sha" "$out" --published "$id"
```

Verify the published checksum, tag commit and latest status before updating Applications.

On ambiguous writes, inspect remote state before retrying. Preserve incomplete drafts and report their IDs. Resume only a matching draft. Upload only a missing DMG and repeat draft verification. If bytes differ, hold publication and request approval before replacing anything. Report a post-publication discrepancy with the live URL immediately. Never silently overwrite assets or delete releases.

## Update Applications

For a new release, use the exact DMG that passed `--published`. When reusing a release, get its ID and tag from `repos/psykadel/Psykadelia/releases/latest`, resolve the tag's full commit SHA and download its Universal DMG into a fresh directory. Apply the same signing, Gatekeeper and image checks above. Run the [verifier](scripts/verify_release.py) with `--published` using that release's ID, tag, SHA and directory. Use `--notarized` only after verifying Developer ID signing and notarization.

Only after verification succeeds, set `dmg` to that image and `tag` to its verified tag. Confirm the SHA-256 still matches. From the project root run the [local installer](scripts/InstallApp.swift) on the read-only mount. Never substitute a development build or disable macOS security checks.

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

Return the **GitHub Release URL**, version, test results, signing limitations and local installation result with path and version. Report local failures separately. Leave a verified live release intact and retry only the local update after resolving the issue.
