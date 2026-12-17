# Psykadelia

A psychedelic music visualizer for Mac.

[Latest release](https://github.com/psykadel/Psykadelia/releases/latest) · [All releases](https://github.com/psykadel/Psykadelia/releases)

[![A singer, a breaking wave, an owl and a spiral of light](docs/screenshots.jpg)](Verification/Loom/gallery.jpg)

[See all 48 scenes](Verification/Loom/gallery.jpg) · [Compare musical responses](Verification/Loom/response.jpg)

## Install

Download the `.dmg` installer from the release page. Open it, drag Psykadelia into **Applications**, then open the app. Requires macOS 14.2 or later.

If macOS says it can’t verify Psykadelia, continue only if you trust the download (you can trust it - says this random dude on the Internet). Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. [More about this warning](https://support.apple.com/en-us/102445)

## Play

The first time you open Psykadelia, click **Enable System Audio** and allow access when macOS asks.

Play music on your Mac. Double-click for full screen. Press **Esc** to return.

Audio stays in memory on your Mac. Psykadelia doesn’t use your microphone or save recordings.

## Build

On an Apple silicon Mac with macOS 14.2 or later and Xcode installed, run this command from the project folder.

```sh
./script/build_and_run.sh
```

The first build downloads Rust into the project and opens `dist/Psykadelia.app`.
