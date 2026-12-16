# Psykadelia

- Work on main. Commit or push only when explicitly requested.
- Keep the README short. Whenever the visuals change, refresh the screenshots with the current renderer and synthetic audio. Check the gallery and musical comparisons too. Keep links relative and verify them against files included in Git.
- Run builds and verification locally. Do not add GitHub Actions workflows for these checks.
- Run tests silently and headlessly where possible. Never include captured audio, personal device details, local paths or credentials in public artifacts.

Use `UPDATE_SCREENSHOTS=1 WIDTH=1920 HEIGHT=1200 ./script/replay.sh gallery gallery` to regenerate the README montage and gallery. For the comparison image, run `RESPONSE_DIR="$PWD/.tools/pairs" ./script/test.sh --expression` followed by `swift script/contrasts.swift .tools/pairs`. Inspect the results before publishing.

When changing Cargo dependencies, review the licenses and update `THIRD_PARTY_NOTICES.txt`. Before public binary distribution, verify the app signature, check the archive for local paths and complete Developer ID signing and notarization.
