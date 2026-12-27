---
name: kbb-go
description: Commit and push release changes, then build, package, publish and install Psykadelia for this Windows PC or Mac. Use when asked to ship Psykadelia or run its release workflow.
---

# Go

One invocation publishes the reviewed source changes, ships **this computer's platform** when it has changed and updates the local app. If GitHub already has the same release, leave its tags, notes and packages untouched. Never wait for another computer, require its package, or leave a successful run in draft.

An explicit `$kbb-go` release invocation authorizes committing the reviewed release changes on `main` and pushing them to `origin/main` in `psykadel/Psykadelia`. A release invocation or direct publish request authorizes this platform's tag, upload, release notes, publication and verified local update, including adding a missing package to a matching live release. Creating, editing, reviewing or previewing the skill alone authorizes none of those writes. Leave repository visibility and CI settings alone.

Read `AGENTS.md`. Detect the native host and follow only its guide. Build locally. Review the README before publishing. Limit build validation to installer integrity and scanning for credentials, personal information and accidental files. Do not run test suites or launch Psykadelia for validation, including on reuse.

| Host | Guide | Native asset |
| --- | --- | --- |
| Windows 11 x64 | [Windows](references/windows.md) | `Psykadelia-vX.Y.Z-Windows-x64.zip` |
| macOS on Apple silicon | [macOS](references/macos.md) | `Psykadelia-vX.Y.Z-macOS-Universal.dmg` |

Stop on an unsupported host. Use the current skill's helpers and clean exports of the pinned source. Require the native build inputs in that commit. Never mix local work into a release. Use an authenticated GitHub CLI. If `gh` is missing on Windows, use the official `cli/cli` Windows amd64 ZIP verified against the release checksums under `.tools` and add its binary directory to this process's PATH only. Never print credentials.

## Review the README first

Before staging, committing, pushing, building or reusing a release, read the proposed `README.md` and compare it with the source and live GitHub releases. Check both platforms’ requirements, install steps, control labels, accessibility settings, feature counts and build commands. Check that relative links and images resolve in the proposed commit. Flag features that only exist in source or on one platform.

Use the paginated release list below to find the highest stable version with each platform’s exact uploaded asset. Link to its release page so readers can see installation notes and checksums. Use one combined link when both versions match, otherwise use separate versioned Windows and macOS links. Never assume the newest release includes both packages.

If anything is inaccurate or missing, show the discrepancy and suggest specific wording or links before proceeding. Keep suggestions separate from the release changes unless the user has authorized README edits. If everything checks out, say so briefly. After publication, recheck the live assets and suggest any newly needed link change. Do not advertise unpublished packages.

## Prepare and publish the source

1. Check the native host, current branch, fetch and push URLs, GitHub CLI authentication, repository permissions and visibility. Require `main`, the intended repository and known visibility. Fetch with `git fetch --no-prune --no-tags origin refs/heads/main:refs/remotes/origin/main`. Check release history and tags as described below before writing.
2. Review outgoing commits and all staged, unstaged and untracked changes. Include only intended release changes. Leave unrelated work and staging intact. Before pushing, scan the selected changes for credentials, personal information and accidental files, including build outputs and local tools. Exclude any such material.
3. For a release invocation, stage explicit reviewed paths and commit only those paths if changed. Use the repository's commit format. Push reviewed outgoing commits with `git push origin main:refs/heads/main`. Skip empty commits and redundant pushes. Never force-push or overwrite local changes. If histories diverge or the push is rejected, inspect the remote before proceeding.
4. Fetch again and confirm local `main`, `origin/main` and GitHub's main ref agree. Pin that full SHA and build only a clean export. Report the pushed commit and any excluded work. If release checks later fail, retain the pushed source.

## Choose the release

1. Use the pinned commit from the source step. Recheck releases and tags after pushing.
2. Review `gh api --hostname github.com --paginate repos/psykadel/Psykadelia/releases` and `git ls-remote --tags origin`. Compare GitHub's latest stable release with the numerically highest stable `vX.Y.Z`. Resolve conflicting histories before writing. Independently find the highest stable version with the exact **native** asset. Ignore drafts and prereleases for both baselines.
3. Before choosing a version or building, resolve the last **native** release's tag to its commit. Compare it with the pinned SHA and inspect the actual diff between the two trees. Ignore changes that do not affect the shipped app or its package, including reverted changes with no net effect. A first supported native build counts as a feature. Use this order of precedence.

| State | Action |
| --- | --- |
| Native asset already published for this SHA, or no net change to this platform's release inputs | **Reuse** the existing package. Skip the build, version bump, tag, draft, upload and release edits. |
| Latest stable tag resolves to this SHA and only the other OS shipped | Build for its version and **add** the missing native asset. If immutable, publish a fresh patch version instead. |
| This host has releasable changes on a newer SHA | **Publish** a new version from the pinned SHA. |
| No releasable changes here | **Reuse** the latest stable native package even if a newer release only serves the other OS. If none exists, report that and leave the installation alone. |

For a new tag, bump from the highest stable version across both systems. Use MAJOR for breaking changes, MINOR for compatible features or PATCH for compatible fixes. Take the highest applicable bump and reset lower fields to zero. Reconcile product history and `engine/Cargo.toml` for the first release. Never move a tag. Check all tags, drafts and prereleases for collisions. Resume only this platform's matching interrupted attempt. If an unrelated draft or tag reserves the number, use the next unused patch. Never publish someone else's draft.

Keep `TAG` as `vX.Y.Z` for Git, version comparisons and package filenames. Prefix the GitHub release `TITLE` with the OS, as in `Windows v2.1.0` or `macOS v2.1.0`. When both packages ship together, use `Windows & macOS v2.1.0`. Leave older version-only titles unchanged on reuse.

## Build and verify

For **publish** or **add**, follow the native guide to build and package. For both public and private macOS releases, sign locally without prompting when Developer ID signing or notarization is unavailable. Verify the signature and include the Gatekeeper warning. Windows signing remains optional.

For **reuse**, download only the named asset to a fresh directory with `gh release download TAG --repo github.com/psykadel/Psykadelia --pattern FILENAME --dir OUT`. Resolve that release's full tag commit.

For every package, follow the native guide's integrity and signing checks. Scan the archive contents and metadata for credentials, personal information, recordings, local paths, debug artifacts and unexpected files. Stop on any finding without printing sensitive values. Record the file size and SHA-256.

Use the [read-only verifier](scripts/verify_release.py) from the project root. Substitute the actual tag, full SHA, package directory and stage below. Use `python` on Windows and `python3` on Mac. Include the native signing flag from the guide on every call when applicable. Compare each reported hash with the local package. Stop on any failure.

```text
python .agents/skills/kbb-go/scripts/verify_release.py TAG SHA OUT STAGE
```

The verifier checks for duplicates at `--preflight`, `--draft` and `--attach`. Exit **3** means the latest stable package for this OS has the same tag commit or identical bytes. Stop all GitHub writes, discard the proposed version and switch to **reuse** with the reported release's tag, SHA and ID. Never bump again to get around a match. Leave any interrupted draft untouched.

For **reuse**, run `--reuse ID` with the selected release ID. If it passes, proceed directly to installation. Report that the release already exists and whether the local copy needed updating. If verification fails, report the discrepancy without publishing a replacement.

For either write path, run `--preflight`, confirm release authorization and recheck remote state immediately before writing. Keep notes concise. Describe actual user-visible changes since the last native version, lead with breaking changes and migration steps, and include the native installation and signing details. Exclude personal data, local paths, debug files, credentials and recordings.

## Publish a new version in this run

Use a temporary draft solely for the upload integrity check. Complete these steps on the current machine without user coordination. Substitute actual values, quote paths and check each exit status.

```text
gh release create TAG PACKAGE --repo github.com/psykadel/Psykadelia --target SHA --title "TITLE" --notes-file NOTES --draft
gh release view TAG --repo github.com/psykadel/Psykadelia --json databaseId --jq .databaseId
```

Review the draft title and notes. Keep the version tag and pinned target explicit on draft edits and publication. Confirm any existing tag resolves to the pinned SHA. Run `--draft ID` to check the title, uploaded bytes, visibility and unchanged main immediately before publishing. One native asset is sufficient.

```text
gh api --hostname github.com --method PATCH repos/psykadel/Psykadelia/releases/ID -f tag_name=TAG -f target_commitish=SHA -f "name=TITLE" -F draft=false -F prerelease=false -f make_latest=true --silent
```

Run `--published ID` to check the live package, tag commit and latest status.

## Add to a live release

Run `--attach ID` to confirm the latest stable release is mutable, tags the pinned SHA and contains only the other package. Record its asset ID, digest, title and notes. Keep the release live. Set `TITLE` to `Windows & macOS TAG` regardless of upload order. Append only this platform's changes, installation steps and required warning to a copy of the current notes. Recheck for concurrent edits. Avoid duplicating an existing section after an interrupted upload. Skip the edit if both the title and notes already match.

```text
gh release edit TAG --repo github.com/psykadel/Psykadelia --title "TITLE" --notes-file MERGED_NOTES
```

Confirm the combined title and merged notes are live and recheck `--attach ID` immediately before upload. Never use `--clobber`.

```text
gh release upload TAG PACKAGE --repo github.com/psykadel/Psykadelia
```

Run `--published ID` and confirm the other asset and previous notes remain intact. If upload fails, inspect remote state. If the package is definitely absent and both the title and notes still match your edit exactly, restore the saved title and notes. Report any partial live change.

## Install and report

Only after `--published` or `--reuse` succeeds, install the exact verified package using the native guide. Report the live URL, version, platform, checks, signing limitations and local installation path and result. Keep it brief.

On ambiguous writes inspect remote state before retrying. Resume only an exact tag, SHA and platform match. Upload only a missing package and reverify. Preserve incomplete drafts on failure and report their IDs. Never replace differing bytes or delete releases. Report any live discrepancy immediately with its URL. Leave a verified release intact on local failure and retry only installation.
