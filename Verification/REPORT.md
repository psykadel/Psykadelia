# Psykadelia v1 verification

Test host was a MacBook Air with Apple M3 and macOS 27.3. The arm64 bundle declares macOS 14.2 as its minimum. This run did not include a separate Mac running 14.2. The build used SwiftPM, Xcode 27.2, project-local Rust 1.100.1 and locked wgpu 24.0.5. Cargo reports a future compatibility warning in the transitive block 0.1.6 dependency. The pinned compiler builds it successfully.

## Automated checks

Run `./script/test.sh`. Six Rust tests passed. They cover 44.1, 48 and 96 kHz tones, channel balance and opposing phases, a transient followed by silence, four-second history wrap, invalid rate and packet length, and delivery of a final short buffer. The C callback harness passed all 15 combinations of mono, split and interleaved stereo with signed 16/24/32-bit integers and 32/64-bit floats. It also checked timestamps, meter levels and unsupported input. No hardware capture is needed for these checks.

The first Swift meter run fed 15,360 stereo frames at 937.5 Hz and 0.3 peak. Both channels measured 0.212132 RMS, with zero drops. An app run later showed stale frames with 800-sample bursts. A deterministic test queued three 256-frame blocks and a final 32-frame tail. It saw zero published frames before the correction. The final worker publishes 768 with a 16 ms timestamp and carries the remaining samples to the next hop.

## What the measurements mean

- The offscreen harness sends timestamped 256-frame synthetic blocks at 48 kHz from a separate producer. It requests 60 frames per second with an absolute schedule. Rendering time includes encoding, submission and waiting for Metal to finish the frame. Lag runs from the end timestamp of the latest analyzed block to that GPU completion. The final image is read back from the GPU.
- Window diagnostics sample actual AppKit display-link callbacks. The figures called **age** measure the latest analyzed input timestamp through return from surface submission. Submission can include waiting for an available drawable. These timings exclude speaker output, Bluetooth delay, display scanout, and the perceptual response of the FFT and smoothing. At 48 kHz the FFT spans 42.67 ms, with a hop every 5.33 ms.
- Process RSS is sampled by ps and excludes some GPU allocations. The headless stability check exercised the shared renderer and DSP. It started before the partial-tail, worker wake and transient refinements. A 256-sample producer does not trigger the partial-tail case. The long run overlapped some UI testing.

## Playback checklist for this Mac

1. Open the signed bundle, click **Enable System Audio**, and respond to the macOS request. If access was previously declined, use **Privacy Settings**, allow system audio and retry. Confirm that a paused player is described as waiting.
2. With existing audio volume and routing unchanged, play a track on this computer in the Spotify desktop app. Check for moving levels and an active near edge. Pause, watch the last rows recede, resume and skip. Confirm sound continues when entering fullscreen and closing the visualizer.
3. If the meter stays silent, check the selected device and compare against a local system sound at the existing listening level. A silent tap does not establish a permission denial. The silent synthetic preview bypasses the tap and cannot prove that hardware capture works.
4. In System Audio, pin an unused output and check waiting. Select Follow Mac Output and confirm recovery. When convenient, reconnect headphones, test sleeping and waking, and check that a missing pinned output is identified. Verify the saved source after relaunch.
5. For a live endurance run, launch with the diagnostic command in the README, play for 15 minutes, inspect 2-second intervals, drops and memory, then quit the app. Do not conflate live playback results with the synthetic run below.

## Results on December 14, 2026

### Live playback

The initial system-audio request remained in AudioDeviceStart for several minutes. The app stayed responsive during the request. The tap subsequently started and a quiet, local three-second 937.5 Hz reference tone produced 0.005 RMS in both channels. This was distinct from the headless meter fixture. During local Spotify desktop playback the tap showed changing left and right levels. On pause, levels went back to zero. Resume, Next and Previous changed the player state without restarting Psykadelia. The desktop player ended paused on its original song at 4:53, compared with 4:52 initially. No system or Spotify volume, account, library or default output settings were changed.

- The app listed five outputs. Pinning the built-in speakers showed waiting on that device. Switching back to Follow Mac Output identified the AirPods. System Profiler still showed the AirPods as the default, at 48 kHz. A later relaunch delivered device buffers without a second setup step. The final normal launch showed waiting on the AirPods without a diagnostic overlay.
- The Full Screen button, double-click, Control–Command–F, Escape, auto-hide and keyboard reveal were exercised. The normal window's backing size was 2200 × 1400. The display link reported 3420 × 2146 in fullscreen. These are backing pixels at the current display scaling.
- In the first active Spotify window intervals, rates were 59.98–60.03 fps. Median input timestamp age through submission ranged from 5.68 to 7.07 ms, with no dropped frames in the capture queue. The [live counter excerpts](live-counters.log) contain no raw audio or track metadata.
- The Spotify test entered fullscreen and showed nonzero levels. Its fullscreen diagnostic intervals included app switching, occlusion or transitions, so they do not establish a steady live fullscreen frame rate. The app skips drawing when occluded, and the next diagnostic interval can include the entire hidden duration. The follow-up tone after switching outputs did not produce a separate usable fullscreen interval. No listening test established gap-free sound at the ear. The measured signals and transport state are the playback evidence.

### Silent fullscreen run after the worker fix

The [final AppKit run](fullscreen-synthetic.log) used a synthetic 48 kHz signal through the same queue and analysis worker. After a 44.74 fps startup interval, 12 consecutive two-second windows measured 59.90–60.05 fps. Their median frame intervals were 16.66–16.67 ms. The largest interval p95 was 16.72 ms. The median of the 12 input-age medians was 5.75 ms, and the highest age p95 was 9.87 ms. The capture queue reported zero dropped samples. A synthetic producer runs at frame boundaries in this mode.

### 15-minute offscreen stability run

This [timed run](metal-soak.log) used synthetic audio while live capture was unavailable. It completed 900.021 seconds without a crash. It did not play music or record the user's audio.

| Measurement | Result |
| --- | --- |
| Metal target | 2880 × 1864 |
| Completed frames | 54,000 |
| Analysis input | 43,200,000 stereo frames, zero drops |
| Render through GPU completion, median / p95 / p99 | 7.14 / 10.39 / 12.68 ms |
| Latest analyzed timestamp to GPU completion, median / p95 | 11.66 / 15.95 ms |
| Frame interval, median / p95 / p99 | 16.63 / 18.61 / 19.30 ms |
| Intervals over 25 ms | 56, with a maximum of 151.41 ms |
| Sampled process RSS after warmup | 16,576–19,408 KiB, final sample 17,536 KiB |

The absolute schedule catches up after stalls. The average works out to 60 fps, with occasional missed frame deadlines. The last ten minutes of RSS samples increased modestly from a low point and remained below the early peak. This single run cannot exclude a slow leak.

[Early synthetic render](Spectral-Tide.png) · [Final GPU readback after 15 minutes](Spectral-Tide-15min.png) · [Automated test log](automated-tests.log)

### Still unverified

A full 15-minute live Spotify session, physical headphone unplug and replug, sleep and wake, deliberate denial and revocation of access, reduced motion on an actual system with that setting enabled, and speaker-to-display latency remain unverified. The soak was synthetic while the live tap awaited access. No privacy control was changed to simulate denial. No default routing or accessibility setting was changed to provoke a device event.
