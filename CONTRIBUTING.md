# Contributing to Psykadelia

Build with the command in the [README](README.md), then run `./script/test.sh`. For analysis changes, also run `./script/test.sh --music`. For renderer changes, run `./script/test.sh --graphics` on a Mac with Metal and include before and after frames from the same synthetic input.

To check the app without capturing playback, run `open dist/Psykadelia.app --args --synthetic` after quitting any running copy.

Keep changes focused. Describe what you heard or saw, how to reproduce it and which checks passed. Use only media you have permission to share. Report security issues [privately](SECURITY.md).

## Render the films

With FFmpeg installed, these commands export the three original performances to `Verification/Loom`. They use synthetic stereo scores and never capture playback. Worlds visits all 48 scenes in order.

```sh
SCORE=2 ./script/replay.sh Heliotrope movie
SCORE=1 ./script/replay.sh Afterimage movie
SCORE=3 GALLERY=170 BRIDGE=55 ./script/replay.sh Worlds movie
```
