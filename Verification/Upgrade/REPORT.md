# Spectral Tide 1.1

[Signed app](../../dist/Psykadelia.app) · [ZIP](../../dist/Psykadelia-v1.1-arm64.zip) · [Silent preview](Spectral-Tide.mp4) · [Visual comparison](comparison.png)

The upgraded renderer averaged **60 fps** on the M3 MacBook Air. In matched two-minute runs, median render time fell **19.1%** and median audio-data age at GPU completion fell **18.6%**. Frame pacing was less consistent, with eleven intervals above 25 ms compared with six in v1.

## Release measurements

| 2880 × 1864 Metal | [v1, 120 s](baseline.log) | [1.1, 120 s](release-120s.log) | [1.1, 900 s](release-900s.log) |
| --- | ---: | ---: | ---: |
| Rendered frames | 7,200 | 7,200 | 54,000 |
| Render ms, median / p95 / p99 | 7.50 / 9.72 / 10.46 | 6.06 / 8.23 / 9.63 | 5.72 / 7.67 / 10.51 |
| Audio-data age ms, median / p95 | 12.44 / 15.69 | 10.13 / 13.66 | 9.77 / 13.06 |
| Frame interval ms, median / p95 / p99 | 16.63 / 18.45 / 19.07 | 16.59 / 19.06 / 19.71 | 16.61 / 18.90 / 19.50 |
| Intervals over 25 ms | 6 | 11 | 93 |
| Longest interval, ms | 33.22 | 73.95 | 75.22 |
| Audio drops | 0 | 0 | 0 |

A separate 48 kHz stereo producer sent identical 256-frame blocks in every test. The 60 Hz loop waited for Metal completion and could catch up after a late frame. [Fifteen minutes](release-900s.png) completed without a crash. Process RSS ranged from 18.2 to 21.8 MiB after startup and finished at 18.7 MiB, excluding some GPU memory. The [earlier v1 soak](../metal-soak.log) recorded 56 long intervals and a 151.41 ms maximum.

At the [3420 × 2146 Retina size](retina-metal.png), the [final offscreen run](retina-metal.log) completed 3,600 frames in 60 seconds with zero audio drops. Render time was 6.18 / 8.69 / 10.69 ms and data age was 10.16 / 14.06 / 16.76 ms (median / p95 / p99). Five intervals exceeded 25 ms.

## Response to a note

Data age measures from the end of the latest analyzed block to GPU completion. A separate [pixel test](../../engine/src/studio.rs) froze camera time and read back the brightest foreground row at each tone after every 256 samples. The original and new meshes were sampled at their corresponding frequency positions.

| Input after silence | [v1](original-onset.log) | [1.1](release-onset.log) |
| --- | ---: | ---: |
| First ≥3 px rise, all tones | 5.33 ms | 5.33 ms |
| Half peak, 110 Hz and 440 Hz | 16 ms | 16 ms |
| Half peak, 8 kHz | 10.67 ms | 10.67 ms |

These times count input samples. All three 18-hop hashes matched across 128 analysis bands. Speaker-to-display latency, including output routing and scanout, remains unmeasured.

## App and motion checks

An [early 1.1 build](early-snapshot.log) delivered 59.78–60.04 fps over 15 consecutive two-second full-screen windows at 3420 × 2146. The release keeps three Metal drawables after [two caused stalls](two-drawables.log). Both [initial](retina-app.log) and [repeat](retina-final.log) checks reached full screen but lost window visibility, preventing an uninterrupted final presentation measurement.

Full Screen, ⌃⌘F, Escape, automatic hiding and ⌘K worked. Normal launch showed System Audio, Full Screen and the AirPods waiting state. Capture and routing code is unchanged. [Spotify playback](../REPORT.md) was last tested in v1.

The [v1](before-sheet.png) and [1.1](after-sheet.png) sheets use the same score. Separate checks covered [twelve signal types](inputs-sheet.png) and [Reduce Motion](reduced-sheet.png). The [tall](portrait-sheet.png) and [ultrawide](panoramic-sheet.png) renders preserved the foreground. The [motion check](motion.log) decoded all 1,800 silent 1080p60 frames with no duplicate consecutive luma frames at 480 × 270. [Preview frames](motion.png) and [the curl detail](closing-detail.jpg) were exported separately from timing.

## Reproduce

```sh
./script/test.sh
./script/soak.sh 120
./script/soak.sh 900
RETINA=1 ./script/soak.sh 60
source script/env.sh
"$CARGO_HOME/bin/cargo" test --manifest-path engine/Cargo.toml --release --locked --offline verification::studio::onset_pixels -- --ignored --nocapture
```

[Automated checks](automated-tests.log) cover ten Rust tests and fifteen PCM formats. [Build and export instructions](../../README.md) include the native display test.

[Archive verification](archive.log) confirmed the extracted executable and local ad hoc signature. Screen and System Audio access may need fresh consent. This Apple silicon build targets macOS 14.2+, tested here on 27.3. The [build](build.log) retains the existing block 0.1.6 future-compatibility warning. The original app, archive and source are in [.tools/v1-frozen](../../.tools/v1-frozen). [Checksums](SHA256SUMS) cover the release, shader and main previews.
