# Immersion for Windows

This experimental path lives in the Windows x64 executable. It uses the Khronos OpenXR loader bundled at build time and the headset vendor’s active runtime. No VR runtime or headset is required for desktop playback. The current release ZIP predates this feature.

## Try it with Quest 3

1. In the Meta Quest Link PC software, select Meta as the active OpenXR runtime. Set up USB Link with a suitable cable or pair Air Link over a reliable local network. Start the PC connection from the headset. Connecting a USB cable for charging alone does not start Link.
2. Build from source following the [Windows instructions](../README.md#build). Run `script\bootstrap.ps1` again if updating an existing checkout. Install the C++ CMake tools in Visual Studio or make CMake available on PATH.
3. Start Psykadelia and enable audio. Check the selected Windows output after Link connects. **Follow Windows Output** follows the default endpoint. A pinned output continues to follow that device.
4. Check **Immersion → Look for Headset** and look ahead in a clear, stationary play area. Psykadelia waits quietly on the desktop until the headset is ready and tracking. Other headsets need tracked stereo views, opaque display, Direct3D 12 and an sRGB swapchain.
5. **Recenter View** or **Ctrl+R** resets the origin and forward direction while keeping the horizon level. Uncheck **Look for Headset** to return to the desktop and stop scanning. Pressing **Esc** in VR also unchecks it.

**Look for Headset** starts unchecked every time you open Psykadelia. With it checked and audio enabled, the app checks about every three seconds while waiting, without displaying messages. Leave Link connected. Take the headset off to pause VR and put it back on to resume. Unchecking the box stops the OpenXR worker.

**Mirror to Display** shows a copy of the left eye. This setting is saved per Windows user. With mirroring off, the display goes dark and the usual controls remain available.

## Visuals and comfort

Allow just over three minutes for the first pass. Each scene lasts about 32 seconds and the Chladni Special lasts 22 seconds. Scenes advance automatically and fade through black. The desktop programme continues on its own schedule while you are in VR.

| First pass | Spectroscope or Special | Where to look |
| --- | --- | --- |
| Sepia | Ocean | Pass between cuttlefish and cross 32 crests of light. Look up for a rippled canopy. |
| Ophanim | Orrery | Fly through seven inclined bead orbits beside the gilded wheels. |
| Aerostat | Aurora | Pass between flights of balloons beneath folded curtains of light. |
| Khepri | Vault | Follow the nave between two ranks of pipes, past winged scarabs and beneath a rose window. |
| Velodrome | Tunnel | Ride past cyclists as the luminous lattice recedes behind you. |
| Chladni | Special | Travel inside a folded flower of vibrating sand. Look through the petals to the outer shells. |

On each pass the five spectroscopes move to different scenes. Over five passes you can see all 25 pairings. Chladni stands alone. It uses the desktop Special’s standing-wave simulation to distribute the sand and lifts the grains into depth with live notes.

Eight braids of light curl in opposite directions above, below and beside you. Beads along the strands pass within arm’s reach, often about half a metre away. Lean toward the strands and they part, then settle back as you return. Both eyes share the tracked head centre so nearby strands fade together.

A kick opens the lower curls, a snare spreads the ribbons and high notes scatter points of light. A pulse travels outward from your position along the route and catches the edges of the sculptures.

The foreground uses the scene palette and the same 128 bands as the spectroscope. It works independently of the scene model and instrument pairing. Distant shapes use about 400 ms of recent spectrum history for gradual changes in scale and brightness. Pitch and stereo position light up individual bands of the distant pattern.

The sky and spectrum appear while the models load. Each eye has its own predicted pose and field of view from OpenXR. Both eyes share a snapshot of the 128 frequency bands, stereo placement and recent audio history from the analyser that drives Hue. Recenter sets the current head position and level forward direction as the reference for the rest of the journey.

You travel straight ahead at 0.4 metres per second from the opening waves. If the models take more than half the first scene to load, Sepia gets another pass. Turning your head lets you look to the sides or back along the route without steering. The beat changes the light and the forms while your speed stays constant. Turn off Windows **Settings → Accessibility → Visual effects → Animation effects** to pause travel, proximity reactions and automatic scene changes. With animation effects off, nearby details fade at a greater distance. Head tracking and recentering still work.

Following the [W3C guidance on vestibular triggers](https://www.w3.org/TR/xaur/), the horizon stays level, near geometry fades and invalid tracking suppresses rendering. Music still produces moving patterns and bright highlights. Comfort varies by person and hardware. Start with a short seated session, keep the boundary enabled and stop immediately if you feel uncomfortable.

## Verification before release

Headless tests check geometry and rendering. They cannot establish headset comfort, Link latency or native refresh performance. Run these checks on Windows before distributing the feature.

- Test the same executable with no runtime, a disconnected headset, USB Link and Air Link. Check the toolbar at multiple display scales. Verify manual exit, reconnect, cancellation during startup, sleep, tracking loss and quitting from VR.
- Play through scene and Special changes with Hue active. Toggle mirroring, minimize, resize and open a menu. Check that head tracking continues, the desktop returns at the current song position, and lighting stays in sync.
- From a stationary seated position, turn through 360°, lean, look up and down and try both forms of recentering. Check for double vision, jumps, shimmer, peripheral motion and highlights. Compare a small lean with a turn in place. Nearby notes should give way on approach while distant landmarks stay anchored. Repeat with reduced motion.
- On an RTX 3060-class system, target 72 Hz first. Launch with `--diagnostics` to see submitted stereo pairs per second, image scale and dropped audio samples on the desktop. Use the runtime’s timing overlay to check CPU and GPU times, dropped frames and reprojection over sustained playback, with and without mirroring. Try 90 Hz only with headroom. The runtime owns refresh. The renderer adjusts the submitted image area after missed periods and restores detail gradually.
- For headless checks, run the ignored Rust library test `immersion::review::stereo` without `STEREO_DIR` to check the geometry, stereo views and positional parallax in six directions for every chapter with a working graphics backend. The [review skill](../.agents/skills/kbb-psykadelia/SKILL.md) describes the private stereo player.
- The ignored library test `immersion::review::foreground_percussion` holds the viewpoint and spectrum fixed to check each drum response independently. It also checks reduced motion and verifies that the previous Special’s sand cannot appear in the next scene.
- The ignored library test `immersion::review::continuous_braids` checks each chapter in six directions as the foreground crosses a section boundary.
- On Windows, the ignored library test `immersion::review::dx12_first_frame` checks both eyes before and after the artwork loads and reports offscreen timings for each chapter at 1024 × 896 per eye. The ignored Windows binary test `immersion::headset_start_and_close` requires a connected, tracked headset. It uses synthetic input and checks shutdown during compilation.
