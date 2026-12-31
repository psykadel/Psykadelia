# Psykadelia

## Visual design

- Keep every scene psychedelic and awe-inspiring, even in quiet passages. Use depth, shifting scale, unexpected forms and light that moves with the music. Avoid cheerful mascots, smiling faces, cartoon styling and playful props. Review scenes together and rework anything that breaks the mood.
- Use Blender Agent Studio for modeling objects and 3D forms. Check proportions, silhouettes, materials and lighting from multiple angles, then inspect the result in the running visualization. Keep the app self-contained and verify that new artwork preserves real-time performance.

## Development

- Get explicit user approval before adding keyboard shortcuts or menu options.
- Work on main. Commit or push only when explicitly requested. Invoking `$kbb-go` to ship includes committing and pushing the reviewed release changes to main.
- Keep the README short. Whenever the visuals change, refresh the screenshots with the current renderer and synthetic audio. Check the gallery and musical comparisons too. Keep links relative and verify them against files included in Git.
- Run builds and verification locally. Do not add GitHub Actions workflows for these checks.
- Run tests silently and headlessly where possible. Never include captured audio, personal device details, local paths or credentials in public artifacts.

Use `UPDATE_SCREENSHOTS=1 WIDTH=1920 HEIGHT=1200 ./script/replay.sh gallery gallery` to regenerate the README montage and gallery. For the comparison image, run `RESPONSE_DIR="$PWD/.tools/pairs" ./script/test.sh --expression` followed by `swift script/contrasts.swift .tools/pairs`. Inspect the results before publishing.

When changing Cargo dependencies, review the licenses and update `THIRD_PARTY_NOTICES.txt`. Check archives for local paths.

- Public and private Mac releases may use local ad hoc signing without Apple notarization. Verify the signature and include the Gatekeeper warning from the macOS release guide for locally signed builds.
- Windows signing is optional. Verify any signature present, publish the ZIP's SHA-256 and disclose unsigned Windows builds and possible SmartScreen warnings.

## Cloud development

Linux is for headless engine work only. Keep native UI, device capture, packaging and release checks on Mac or Windows. Use Rust 1.100.1, a Vulkan driver (software is fine) and FFmpeg. The scripts use the cloud Rust cache and can fall back to Chromium’s SwiftShader when there is no system driver.

- Run `./script/bootstrap.sh` if the Cargo cache is cold or dependencies changed. Then use `./script/build_and_run.sh --build` and `./script/test.sh`.
- Run `./script/build_and_run.sh --verify` for a small synthetic audio and graphics check. Run without arguments for a silent contact sheet in `Verification/Loom/cloud-sheet.png`. Use `./script/soak.sh 10` for a 10-second stability check at 640×360.
- For a short motion check, run `WIDTH=384 HEIGHT=216 START_FRAME=780 END_FRAME=810 GALLERY=60 SCENE_ROUTE=14 ./script/replay.sh cloud-motion movie`. Check the result with `python3 script/check_preview.py Verification/Loom/cloud-motion.mp4`. Change the scene ID to inspect other visuals.

Keep cloud renders local. Software rendering can take a minute to start. Use native hardware for frame timing and release screenshots.
