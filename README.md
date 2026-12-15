# Psykadelia

A psychedelic music visualizer for Mac. Watch the spectrum fold into wings, waves and spirals that move with the bass, beat and voice.

[![A singer, a breaking wave, an owl and a spiral of light](docs/screenshots.jpg)](Verification/Loom/gallery.jpg)

[See all 48 scenes](Verification/Loom/gallery.jpg) · [Compare musical responses](Verification/Loom/response.jpg)

## Play

Start music on your Mac, open Psykadelia and allow **System Audio**. Double-click for full screen. Press **Esc** to return.

Audio stays in memory on your Mac. No microphone, recording or account required.

## Build

On an Apple silicon Mac with macOS 14.2 or later and Xcode installed, run this command from the project folder.

```sh
./script/build_and_run.sh
```

The first build downloads Rust into the project and opens `dist/Psykadelia.app`.
