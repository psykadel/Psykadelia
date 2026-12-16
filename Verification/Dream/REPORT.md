# Psykadelia 1.2

The film and individual frames were local test outputs. The gallery below shows seven moments from the run.

![Seven moments in Afterimage](gallery.jpg)

**Watch the break at 1:02.** The tunnel opens onto a trio of jellyfish. The drums fall away, then return at 1:08. Watch the jellyfish contract and release waves of light when the bass comes back. This sequence comes from the audio. The engine receives only stereo samples and their timestamps.

| Starts in the film | Scene | What moves |
| --- | --- | --- |
| 0:00 | Seraph | Light folds into wings that open with the stereo field. |
| 0:07 | Marble | Ripples displace streams of liquid color. |
| 0:22.5 | Quasar | The bass pulls a ring of gas around a dark core. |
| 0:34 | Lotus | Repeating patterns reshape illuminated petals. |
| 0:50 | Enamel | A tunnel of inlaid eyes turns and opens on accents. |
| 1:02 | Medusa | Three jellyfish drift through a column of light. |
| 1:16 | Oracle | Stereo movement and bass animate an iris inside luminous feathers. |

## How closely does it follow the music?

- **Bass and rhythm.** Stereo filters track the sub-bass, drum body and high-frequency attacks independently of the 128-band FFT. Interval voting searches 68–184 BPM. Repeated accents, stereo width and changes in spectral balance guide the next scene. A real strike can launch a ripple immediately, even with no confident tempo.
- **Missing beats.** 28 jittered kicks and four omissions produced 28 launches at each of 44.1, 48 and 96 kHz. The tempo clock stayed active through a missing kick. No ripple filled the gap. The same samples delivered in uneven blocks reproduced the same spectrum, beat phase, pattern and scene transition.
- **Different material.** Controlled inputs covered 75–172 BPM, swung subdivisions, missing drums, tempo steps, sustained tones, chords and noise. On the 96-second score, the tracker was within 3 BPM of 120 with confidence above 0.5 for all 8,625 analysis hops in the steady passages at 10–24, 34–48 and 70–88 seconds. In the syncopated break the estimate sometimes moved to 96 BPM with low confidence. Tempo estimates are less reliable during syncopation and tempo changes.
- **Level.** At both full level and −24 dB, the same music produced 150 launches and seven worlds. At −48 dB it produced 75 launches and five worlds. Mono and phase-inverted stereo preserved the groove.
- **Picture.** In those same steady passages, the upper scene changed more in the four frames following each of 92 kicks than in the four preceding it. Mean absolute pixel change increased **1.89×, 1.95× and 1.96×** in the three sections. This image measurement includes movement and brightness. It excludes the foreground trace. All 5,760 frames decoded, with no consecutive identical reduced luma frames. The biggest single-frame change in mean luma was 2.90 code values. The H.264 and stereo AAC streams each run 96 seconds.

## Response time

**Signed app, 3420 × 2146 fullscreen.** Across 18 consecutive two-second windows with silent synthetic input, the median rate was **60.00 fps**. Median frame interval was 16.67 ms. No interval exceeded 25 ms, and no audio blocks dropped. The medians of the window medians were 1.65 ms for submission and 3.93 ms for audio-data age at submission. The highest window p99 values were 3.15 and 7.66 ms respectively. These values end at submission, before the GPU finishes.

**Input needed to move a pixel.** After silence, 44 Hz, 110 Hz, 440 Hz and 8 kHz each moved the foreground at least three pixels on the first 256-sample hop, equivalent to 5.33 ms at 48 kHz. Half-height took 16 ms at the three lower frequencies and 10.67 ms at 8 kHz. All 18-hop spectrum hashes matched 1.1 for the three shared frequencies. This probe freezes the camera and counts samples.

**From scheduled note to rendered motion.** In 48 independently timed attacks at 3420 × 2146, the first frame with a three-pixel rise completed after **25.17 ms median, 35.62 ms p95 and 37.95 ms maximum**. The notes started at different offsets within both the 256-sample audio blocks and the 60 Hz frame cycle. This includes waiting for a block, analysis, frame scheduling and Metal completion. The test checked pixels by readback after timestamping each candidate. It excludes hardware input, the compositor, display scanout and speaker delay.

The same 48 notes on 1.1 took 20.86 ms median and 29.72 ms p95. I repeated the test in reverse order, first 1.1 and then 1.2. Pooling 96 events per version, 1.1 took 20.63 ms median and 29.80 ms p95. Version 1.2 took **25.29 ms median and 34.10 ms p95**. The median increase was about 4.7 ms. Individual runs report the nearest sample index for each percentile. The pooled median averages the two middle observations. The baseline used the frozen 1.1 engine with the same probe added. All four runs had zero audio drops.

## Sustained Metal performance

Apple M3 MacBook Air, release builds, same 48 kHz stereo producer and 60 Hz offscreen loop. Render time includes the wait for GPU completion. Audio-data age starts at the end of the latest analyzed block. Each triple is median / p95 / p99 in milliseconds.

| Measurement | 1.1 · 2880 × 1864 | 1.2 · 2880 × 1864 | 1.2 · 3420 × 2146 |
| --- | ---: | ---: | ---: |
| Time | 2 min | 2 min | 15 min |
| Frames | 7,200 | 7,200 | 54,000 |
| Render | 5.42 / 6.59 / 7.29 | 8.29 / 11.02 / 12.83 | 8.31 / 11.36 / 13.40 |
| Audio-data age | 9.76 / 12.54 / 13.26 | 12.14 / 15.93 / 18.03 | 12.15 / 16.32 / 18.52 |
| Frame interval | 16.60 / 18.80 / 19.33 | 16.62 / 18.40 / 19.10 | 16.63 / 18.40 / 19.11 |
| Renders over 16.67 ms | 1 | 22 | 78 |
| Intervals over 25 ms | 3 | 10 | 46 |
| Longest interval | 34.19 | 71.53 | 69.23 |
| Dropped audio frames | 0 | 0 | 0 |

The new worlds cost 2.87 ms more per median render in the matched runs. Median audio-data age at GPU completion rose 2.38 ms. The offscreen loop catches up after a slow frame, so average frame rate can hide individual stalls. The 15-minute test process used 19.1–24.8 MiB of resident memory in 30-second samples after startup. RSS does not measure all Metal allocations.

Side-by-side frames use the identical diagnostic score and timestamps in 1.1 on the left and 1.2 on the right.

The engine shades a field of up to about 1.08 million pixels. Bloom uses two smaller targets. The spectral mesh, arcs, luminous foreground and sparks draw at native resolution. Compositing directly into the drawable brought an experimental six-world Retina run from 14.91 ms to 10.26 ms at p95. There is no previous image in the effect chain.

## Scope and reproduction

All 19 standard Rust tests and 15 PCM conversion cases passed. Additional checks covered quiet and loud inputs, Reduce Motion, portrait and ultrawide.

The app uses the existing Core Audio tap. These 1.2 checks used synthetic audio and never started user playback. Live Spotify, output changes and physical speaker-to-display latency were not retested. See the [original device checks](../REPORT.md). The preview soundtrack is entirely synthesized. The application captures no microphone input and saves no listening history.

[Current build instructions](../../README.md) · [Tests](../../script/test.sh) · [Exports](../../script/replay.sh)

Run the following from the repository root on Apple silicon after bootstrap. Run each timed test on its own.

```sh
./script/test.sh
./script/soak.sh 120
RETINA=1 ./script/soak.sh 900
source script/env.sh
for check in onset_pixels event_to_frame afterimage_track afterimage_dynamics; do
  "$CARGO_HOME/bin/cargo" test --manifest-path engine/Cargo.toml --release --offline --locked "verification::studio::$check" -- --ignored --nocapture
done
```
