# Psykadelia 2.0 · Listening and performance notes

December 15, 2026 · Build 4 · Apple M3 · macOS 27.3 · Metal · Local arm64 release

[Gallery](gallery.jpg) · [Build and test](../../README.md)

**The signed app held 59.96–60.03 fps at 3420 × 2146.** The median time from a new tone to the first responsive frame on the GPU was **25.52 ms** in a separate offscreen test. Both runs used synthetic stereo. Physical playback and display delays remain unmeasured.

## What to watch

Follow a single hit. In Seraph the spectrum becomes wings. In Breaker it lifts the crest of a wave. In Canticle it rolls away from the singer’s lips. Six different paths connect the shapes.

| Film | Where to look |
| --- | --- |
| Heliotrope · 1:36 | Follow the wordless lead in Canticle at 0:18. Watch the whale fold into a tunnel at 1:15 and Firebird return at 1:26. |
| Afterimage · 1:36 | Drums arrive at 0:08, drop out at 0:24, return at 0:32 and move to half time at 0:48. |
| Worlds · 2:16 | The entire 48-scene gallery in order, performed to Glasshouse. Try Draco at 1:20 or the dancer at 1:54. |

All three films use the app’s analysis and shaders with original synthesized music. Only Worlds forces the scene order. All 19,680 frames decoded at regular 60 fps intervals, with 74 named chapters and equal audio and video durations in each film. No consecutive frames had identical luma at 480 × 270. Each lossless still matched its own 1920 × 1200 Metal render pixel for pixel.

## Music and variety

The contour maps 128 logarithmic bands from 32 Hz to 18 kHz onto each shape. Stereo weights its two sides. Four seconds of history fill in the folds. A 2048-sample stereo Hann transform advances every 256 samples. A faster window of 512 samples at 48 kHz detects new energy separately in the center and stereo difference. Its displacement fades as the precise spectrum catches up. A separate detector follows drum transients.

Pitch, vibrato, vowel color, breath and emphasis guide a thread of light along a lead and its harmonics. Harmony, tension, resolution and dynamics steer broader changes in light, gesture and scene. **There is no word recognition, lyric access, source separation or emotion classifier.** An instrument can trigger vocal effects. A short in-memory timbre comparison can recall shapes from 16–160 seconds earlier. The app never saves or sends captured samples or listening history.

The tests supply the analyzer only with stereo samples and timing. Results describe these generated performances, including swing, odd groupings, tempo changes, doubled leads, room reflections and overlapping percussion.

| Check | Observed result |
| --- | --- |
| 15 rhythm patterns | Mean 97.6% at the intended tempo and phase after warm-up, 100% allowing half or double tempo. Tolerances were 3.2% and 0.101 beat. No trusted tempo in six unmetered passages. |
| Beat-driven rotation | 410 of 420 reference beats matched, five extras. Matched median phase error 4.88 ms, p95 14.20 ms, before rendering. |
| Wordless lead | 47 of 50 attacks within 215 ms, 14 extras. Median 90.7 ms, p95 122.7 ms. Pitch within 0.8 semitone on 10,174 of 10,366 interior samples after compensating for the trailing window’s 30 ms center. |
| Rapid vowel changes with reflections | 79 of 88 at 161 ms spacing, no extras. Median 63.7 ms. The spectrum moves before this estimate settles. |
| Held chords | All 288 major or minor signs and root directions matched over 12 roots, three inversions and four sound treatments. Two had weak evidence. No false turns. |
| Full arrangements | 12, 12 and 13 scenes in Afterimage, Heliotrope and Glasshouse. Opening at 60 different passages gave 24 distinct second scenes. Median first change 4.02 s, p95 5.26 s. |
| 16:28 simulated set | 111 cues, 107 distinct ordered pairs over 110 changes. All 48 scenes appeared by 7:42. Median gap 8.63 s. Each complete 96-second window tested contained at least nine scenes and at most two visits to any one. |

In Heliotrope the **vocal light control** averaged 0.725 during 0:01–0:21 and 0:41–1:27. It fell to 0.062 during the instrumental break at 0:25–0:39. Three extra accents occurred during that break.

After the first 513 ms of each rated bar, the estimated **major or minor character** matched 46/48 bars in Afterimage and 29/29 in Heliotrope. In the same order, 39 of 47 and 29 of 30 reference chord changes had a response within 71–786 ms. The tracker flagged 44 and 41 turns in total.

During steady sections of Afterimage, **tempo** stayed within 3 BPM of 120 across five mix levels from 0 to −48 dB, in mono and with one channel inverted. A heavily limited version held for 99.33% of those hops. The quietest mix produced eight scenes, the loudest twelve.

### Drum attacks in full mixes

A match falls within 40 ms after a marked hit. A broad impact can excite several registers. Sub-bass notes can also trigger the low register.

| Register | Marked | Earlier matches | Final matches | Final extras |
| --- | ---: | ---: | ---: | ---: |
| Bass impacts | 310 | 291 | 291 | 95 |
| Snare-like attacks | 168 | 25 | 165 | 8 |
| Treble attacks | 1,163 | 588 | 1,015 | 35 |

The short-window detector reduced extra mid-register responses from 99 to 8. Extra treble responses increased from 10 to 35. In isolation over sustained bass, all 600 high attacks were detected across six sample rates from 44.1 through 192 kHz with no false mid-register hits.

**On screen**, whole-frame luma moved more in the four frames beginning at each of 104 primary kicks in Afterimage than in the previous four. Of all 30 offsets within a beat, the actual kick gave the strongest median ratio at 1.73×. Median movement peaked three frames later. The upper crop alone responded more strongly on 91 of 92 tested kicks. This measures musical alignment within a rendered film.

## How fast does a note reach the picture?

1. For **input sensitivity**, freeze other controls and introduce 44 Hz, 110 Hz, 440 Hz or 8 kHz from silence in each of 48 scenes. All 192 trials at 1440 × 900 moved a vertex at least three pixels and changed five or more pixels in an 11 × 11 patch after 256 samples, or 5.33 ms at 48 kHz. Half-peak displacement took 10.67 ms of input at the median and at most 16 ms.
2. To measure **elapsed time**, send 48 staggered tones to the worker while Metal draws at 60 Hz. Require both a 0.075 rise in the correct band and five changed pixels nearby. At 3420 × 2146, scheduled onset to GPU completion was **25.52 ms median, 37.41 ms p95, 38.40 ms maximum**, with zero input drops. The 12 sub-bass attacks at 44 Hz had a 26.59 ms median. Timing stops before diagnostic readback. Ongoing motion can contribute to the pixel count. Two alternating runs per version during development gave 30.02 ms median before the fast window and 26.06 ms with its prototype.
3. The frame tables measure **audio age** from the end of the newest analyzed sample block. A sustained note can supply fresh data every hop. Age alone cannot tell when a note first appeared.

### Separating overlapping sounds

Median sample time to a 0.075 band increase over 32 alignments at 48 kHz. In the chord test a quieter note enters the stereo difference channel against a centered three-tone chord.

| Input | Full window | New live edge |
| --- | ---: | ---: |
| 44 Hz alone | 9.00 ms | 6.00 ms |
| 440 Hz alone | 7.67 ms | 5.33 ms |
| 8 kHz alone | 6.50 ms | 4.33 ms |
| 110 Hz over the chord | 32.83 ms | 7.67 ms |
| 440 Hz over the chord | 16.67 ms | 7.83 ms |
| 8 kHz over the chord | 10.83 ms | 5.67 ms |

Masking still matters. With a quiet 44 Hz tone in the same center as the chord, both paths took 43.5 ms. Across the three compositions, no fast rise above 0.08 fell by more than 0.04 on the next hop.

### Comparing equal-level passages

The [paired frames](response.jpg) use the same backing, render time and stereo RMS of 0.1 over 512 ms. Each of 336 comparisons changed at least 100 pixels at 800 × 500. Identical takes produced identical pixels. The table shows the fraction of pixels changing by at least eight code values in any RGB channel across 48 scenes. Pose and lighting both count.

| Acoustic change | Lowest area | Median area |
| --- | ---: | ---: |
| Vowel color | 12.85% | 30.62% |
| Downward vs upward pitch bend | 56.58% | 83.08% |
| Adding vibrato | 7.93% | 23.59% |
| Left vs right position | 48.54% | 79.91% |
| Reversing the polarity of one channel of a note | 0.10% | 0.69% |
| Changing the direction of a bass slide | 43.20% | 74.82% |
| Changing the pitch of a short metallic hit | 23.38% | 41.80% |

A second test froze the spectrum and animation clock at six musical moments. Removing lead, sub, kick, snare, treble and harmonic controls one family at a time affected every scene. Median changed area ranged from 0.20% for a metallic tick to 69.66% for sub-bass. Moving the glint to the measured frequency and turning the helix back into view helped the weakest treble response grow from 32 to 186 pixels at 960 × 600.

### Continuity and fine detail

In portrait windows, broad forms pull back and Leviathan turns toward the surface. Both ends of all 2,256 directed pairs were compared with their settled scenes at blend values of 0.0001 and 0.9999, one bridge per pair. Across 9,024 comparisons, the largest mean RGB differences on a 0–255 scale were 0.00135 at 624 × 390 and 0.00141 at 574 × 986. No channel changed by more than 24.

To check shimmer, pan advanced in quarter-pixel camera steps while the clock and score stayed fixed. For nine triplets per scene at 1280 × 800, each middle frame was compared with the average of its neighbors. Filtering sparks and reducing double movement cut the share of pixels off by at least 24 in any channel from 4.74% to 0.17% in Synapse and from 0.68% to 0.09% in Arbor. Across scenes the median fell from 0.127% to 0.100%.

## Frame pacing

All timed runs used synthetic 48 kHz stereo at 3420 × 2146. Filaments, particles and final compositing use native resolution. The softer light field uses about 1.075 million pixels plus smaller bloom buffers. Only the current scene and its transition partner run. The app takes a fresh snapshot after drawable acquisition and command preparation. Film exports ran separately.

### Signed fullscreen app

In 34 two-second reports the median rate was **60.00 fps**. The app received 3,632,640 stereo frames including startup, with no drops, frame gaps over 25 ms or audio ages of one second or more.

| Measurement | p50 | p95 | p99 | Largest observed |
| --- | ---: | ---: | ---: | ---: |
| Frame interval | 16.66 ms | 16.99 ms | 17.39 ms | 21.00 ms |
| Latest audio at submission | 4.28 ms | 6.60 ms | 7.29 ms | — |

The table uses the median of each reported percentile. The age log has no absolute maximum. Startup returned control after 4.2 ms and reached ready at 7.39 seconds including fullscreen entry and shader preparation. A reactive flower covers longer launches. Two earlier 2.0 runs also had 60 fps medians and no gaps over 25 ms. The warm launch reached ready in 0.59 seconds.

Hidden AppKit checks passed at 570 × 405, 570 × 980, 1100 × 700 and 1710 × 1073 points, covering first run, a long device name, recovery actions, fullscreen labels, hover, fade and reveal. Two windowed launches produced no visible display callbacks while the Mac was idle. Windowed pacing remains unverified.

### Offscreen Metal timing

A separate producer sends 256-sample blocks. Each draw waits for GPU completion. Groups of three figures give p50 / p95 / p99 in milliseconds and include that wait. The test targets 60 starts per second and catches up after stalls. Both builds ran on this Mac with the same input. Earlier 2.0 numbers predate the final particle and portrait changes.

| Build and run | Frames | Render to completion | Newest audio at completion | Frames taking over 16.67 ms | Input drops |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1.2 · 60 s | 3,600 | 9.88 / 11.60 / 13.36 | 13.69 / 16.78 / 18.24 | 2 | 0 |
| 2.0 earlier · 60 s | 3,600 | 10.45 / 14.35 / 16.01 | 15.65 / 19.73 / 21.52 | 1 | 0 |
| **2.0 final · 60 s** | 3,600 | **9.98 / 12.16 / 14.61** | **14.96 / 18.64 / 20.06** | 0 | 0 |
| 2.0 earlier · 900 s | 54,000 | 9.32 / 12.77 / 14.40 | 14.19 / 18.35 / 20.23 | 27 | 0 |
| **2.0 final · 900 s** | 54,000 | **9.57 / 12.78 / 14.52** | **14.43 / 18.47 / 20.32** | 24 | 0 |

Against 1.2, the final minute run added 0.10 ms median and 1.25 ms p99. All 3,600 frames rendered within 16.67 ms. The longest interval between starts was 22.11 ms. Heat and competing work can influence these separate runs.

The earlier 15-minute test ran in 900.03 seconds. Median, p95 and p99 frame intervals were 16.60, 19.76 and 21.07 ms. Two intervals exceeded 25 ms, the longest 86.30 ms. Sampled process memory rose from 80.1 to 82.6 MiB.

The **final 15-minute run** delivered all 43.2 million stereo sample frames in 900.03 seconds. Frame intervals were 16.60 / 19.63 / 20.74 ms. Sampled process memory rose from 80.34 to 82.25 MiB including growing timing arrays. GPU memory was not measured separately.

Seven intervals exceeded 25 ms. Four had most of the gap outside rendering. The two longest were 88.15 ms going from Enamel into Evergarden and 69.03 ms in Evergarden 1.5 seconds later. Of those totals, 86.92 and 68.09 ms were spent awaiting completion, including thread scheduling. These stalls remain visible in the results. The counters cannot isolate GPU execution from scheduling.

### Scene costs

At 0:34 in Afterimage, the same mix drove every scene and each transition to its next gallery neighbor. In four warm-up and 80 measured frames per case, Braid had the slowest individual p99 at **11.86 ms**. Helix into Plume had the slowest transition p99 at **14.63 ms**. All 96 cases stayed under 16.67 ms at p99.

An exhaustive check also rendered all 2,256 ordered scene pairs at the midpoint of each of six paths, holding the music at 34.05 seconds. Across all 13,536 frames the combined p50 / p95 / p99 was 7.79 / 13.20 / 15.37 ms. The maximum was 32.93 ms and 42 frames exceeded 16.67 ms. Six frames per pair suffice only for a rough ranking. On a moving passage with 80 timed frames per pair, the eight highest-median pairs all came in under budget at p99. Luna into Magnolia was slowest at 16.21 ms.

A targeted replay used 240 measured frames per case on a standard mix. Enamel into Evergarden peaked at 16.62 ms and 15.34 ms on two passes. Evergarden alone peaked at 13.83 ms and 12.34 ms. Across 13 cases and 3,120 frames, three took longer than 16.67 ms and none exceeded 25 ms. A second run repeated the Evergarden sequence with 480 frames per case and the same 244 cached analysis frames. Of 2,400 renders, 12 took longer than 16.67 ms. The slowest p99 was 17.12 ms and the longest render was 17.51 ms. Neither test reproduced the two long stalls. Their cause remains unresolved.

To rerun this route, use `COST_ROUTE=1,26,26,1,26,26,13,13,17,17,30,46,11,30 COUNT=240 ./script/test.sh --cost` from the project root. For the longer check, run `COST_ROUTE=1,26,26,1,26,26 COUNT=480 ./script/test.sh --cost`.

## Scope and reproducibility

This ad hoc signed build requires Apple silicon and macOS 14.2 or later. The private, unmuted output tap is unchanged. Local signing can trigger a fresh permission request. This pass did not repeat [live Spotify and audio route testing](../REPORT.md), exercise another Mac or measure speaker, headphone or physical display delay.

All 95 Rust tests passed across the core, extended and rendering suites. The native bridge passed 15 PCM conversion cases. Final stills showed the opening form responding and settling into darkness with Reduce Motion enabled. The packaging update added license notices and stripped local build paths. All seven files of the extracted ZIP matched the app byte for byte. Both copies passed signature verification. Timings above predate this packaging update. The executable links only to system libraries. See the scripts for [build checks](../../script/test.sh) and [film exports](../../script/replay.sh). The app, ZIP, films, stills and logs are local outputs. Where the local manifest is available, run `shasum -a 256 -c Verification/Loom/SHA256SUMS` to check the local release and previews.
