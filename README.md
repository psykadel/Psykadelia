# Psykadelia

Psykadelia 1.1 is a native Apple silicon visualizer for macOS 14.2 and newer. The app is signed for local use and runs independently of the source tree, Rust, or Xcode. The signature is ad hoc. This build is not notarized for distribution.

[Visual comparison](Verification/Upgrade/comparison.png) · [Performance report](Verification/Upgrade/REPORT.md)

The [app](dist/Psykadelia.app), [signed ZIP](dist/Psykadelia-v1.1-arm64.zip) and [silent preview](Verification/Upgrade/Spectral-Tide.mp4) are local outputs. Use the build and preview commands below to generate them after cloning. Links to diagnostic logs and extra renders in the verification reports refer to the original test machine.

## Spectral Tide

The bright line nearest you shows the newest spectrum, with bass on the left and treble on the right. Older sound recedes through a thin, luminous surface. Sustained passages pull that surface into wings, an iris or a twisting pair of loops. The aperture changes with the balance of bass and treble. Tiny lights follow individual peaks. When the music stops, the shape relaxes as the last few seconds of sound roll away.

![Spectral Tide in the middle of a swell](Verification/Upgrade/after.png)

## Listen

1. Click **Enable System Audio** and allow the macOS request. If the app says it is connecting, check for a macOS sheet or a prompt behind another window.
2. Start music on this Mac. In Spotify, choose this computer as the playback device. Audio sent to a separate Spotify Connect player does not pass through this Mac.
3. Leave **System Audio → Follow Mac Output** on for headphones and speaker changes. To watch a particular output, select it instead. This only chooses a tap. It leaves the Mac’s default device, volume, and playback alone. The app remembers that selection. Spectral Tide automatically balances its response to the music.

If you see **Waiting for audio**, check that music is playing through the selected output. A silent meter alone cannot distinguish a paused player, a quiet source, or missing access. Use **Privacy Settings** to check **Privacy & Security → Screen & System Audio Recording** and enable system audio for Psykadelia. Select **Retry** or quit and reopen if macOS asks. A newly signed local build may need fresh permission. No microphone, Spotify login, virtual audio device, or network connection is used by the app. It responds to every app playing on the selected output. There are no audio files, uploads, or saved listening histories.

## Controls

Move the pointer or press ⌘K to show the controls. They fade when idle. Double-click the canvas, use **Full Screen**, or press ⌃⌘F. Press Escape to return to a window. The View menu independently toggles **Petal Curl**, **Shift Palette**, **Bloom**, and **Long Trails** with ⌘1 through ⌘4. These artistic switches reset at launch. macOS Reduce Motion suppresses drifting and the petal fold while keeping the spectrum responsive.

## Build on Apple silicon

Install Xcode with a macOS SDK supporting process taps, then run these commands from the project root.

```sh
./script/bootstrap.sh
./script/build_and_run.sh --build
open dist/Psykadelia.app
```

Bootstrap verifies the official rustup download and caches Rust 1.100.1 with the Cargo.lock dependencies under .tools. Neither shell profiles nor the global PATH are edited. Only bootstrap needs network access. The build uses SwiftPM and offline Cargo. The Codex Run action uses **script/build_and_run.sh** to close this project's instance, rebuild, sign, verify and open the bundle. Use **--verify** to check the process after launch. Build artifacts are ignored. Run `./script/package.sh` to build, verify, archive and check the extracted app. Pass `--built` to package the existing signed bundle.

## Verification

```sh
./script/test.sh
./script/soak.sh 900
open -n dist/Psykadelia.app --args --synthetic --diagnostics --fullscreen
```

The first command exercises DSP, the real C conversion callback and its worker handoff without permission or playback. The second uses hardware Metal with synthetic audio offscreen. It prints wall time, CPU process RSS in KiB, frame pacing and timing, and saves its final 2880 × 1864 BGRA frame under .tools. The final command is a **silent** app preview. Omit **--synthetic** for live playback. The optional diagnostic overlay and console counters are disabled in normal launches. To collect them use `open -n --stdout /tmp/psykadelia-timing.log dist/Psykadelia.app --args --diagnostics`. This explicitly requested log includes levels and performance counters, never PCM or track names.

See the [1.1 performance and visual checks](Verification/Upgrade/REPORT.md) for measurements and the [original playback notes](Verification/REPORT.md) for the Spotify and headphone test sequence.

## Silent visual checks

The following developer tools use FFmpeg and synthetic audio generated in memory. They need no playback or capture access. Export separately from timing runs.

```sh
./script/replay.sh preview stills
CASES=1 WIDTH=1440 HEIGHT=900 ./script/replay.sh inputs stills
REDUCED=1 ./script/replay.sh reduced stills
./script/replay.sh Spectral-Tide movie
python3 script/check_preview.py Verification/Upgrade/Spectral-Tide.mp4
```

The stills command prints its working folder under `.tools/studio` and writes a contact sheet to `Verification/Upgrade`. By default, the movie covers 30 seconds at 1920 × 1080 and 60 fps. The preview is silent and uses the app’s Metal pipelines. Movies are ignored by Git. The preview and its tools stay outside the app bundle.

## Source map

- **Sources/Psykadelia** owns AppKit, the Metal layer, device selection, permissions and lifecycle. The session serializes HAL operations away from the main thread and checks the output inventory once per second. It tears down the I/O procedure, private aggregate, then the tap.
- **Sources/Bridge** converts packed native-endian float32, float64 and signed 16/24/32 PCM in planar or interleaved buffers. Stereo uses the first two channels of output stream zero. Mono is duplicated. The real-time callback sends timestamped blocks through a bounded queue and signals the worker. It never waits for the visualizer.
- **engine/src/analysis.rs** computes stereo levels, waveform, 128 log bands, spectral flux, group peaks, energy and four seconds of history. A 2048-point Hann FFT packs both channels to preserve phase-inverted material. Hops are 256 samples. Normalization, attacks and release use elapsed audio time.
- **engine/src/gpu.rs** defines the Visual interface. Visuals encode their commands before taking the latest analysis snapshot. **tide.wgsl** builds 29,792 shared points in a compute pass and renders luminous strips, thin-film shading, note highlights and the live foreground curve. Two reduced-resolution textures spread light within the same frame. **renderer.rs** handles the Metal surface and test-only readback.
- **engine/src/studio.rs** supplies the deterministic score, input variations and single-hop pixel probe for verification builds. The app’s silent diagnostic mode uses a separate synthetic clock. Neither test source plays audio.
- **script/icon.swift** draws the app icon. Regenerate with `swift script/icon.swift` followed by `iconutil -c icns .tools/AppIcon.iconset -o Resources/AppIcon.icns`.

The design takes inspiration from [WhiteCap’s frequency visualization](https://www.soundspectrum.com/whitecap/Documentation/background.html). The geometry, shader, icon and animation here are original. The audio integration uses [Apple’s process tap API](https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps).
