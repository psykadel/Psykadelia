# Psykadelia

## Visual design

- Keep every scene psychedelic and awe-inspiring, even in quiet passages. Use depth, shifting scale, unexpected forms and light that moves with the music. Avoid cheerful mascots, smiling faces, cartoon styling and playful props. Review scenes together and rework anything that breaks the mood.
- Use Blender Agent Studio for modeling objects and 3D forms. Check proportions, silhouettes, materials and lighting from multiple angles, then inspect the result in the running visualization. Keep the app self-contained and verify that new artwork preserves real-time performance.

## Development

- Work on main. Commit or push only when explicitly requested. Invoking `$kbb-go` to ship includes committing and pushing the reviewed release changes to main.
- Keep the README short. Whenever the visuals change, refresh the screenshots with the current renderer and synthetic audio. Check the gallery and musical comparisons too. Keep links relative and verify them against files included in Git.
- Run builds and verification locally. Do not add GitHub Actions workflows for these checks.
- Run tests silently and headlessly where possible. Never include captured audio, personal device details, local paths or credentials in public artifacts.

Use `UPDATE_SCREENSHOTS=1 WIDTH=1920 HEIGHT=1200 ./script/replay.sh gallery gallery` to regenerate the README montage and gallery. For the comparison image, run `RESPONSE_DIR="$PWD/.tools/pairs" ./script/test.sh --expression` followed by `swift script/contrasts.swift .tools/pairs`. Inspect the results before publishing.

When changing Cargo dependencies, review the licenses and update `THIRD_PARTY_NOTICES.txt`. Check archives for local paths.

- Public and private Mac releases may use local ad hoc signing without Apple notarization. Verify the signature and include the Gatekeeper warning from the macOS release guide for locally signed builds.
- Windows signing is optional. Verify any signature present, publish the ZIP's SHA-256 and disclose unsigned Windows builds and possible SmartScreen warnings.
