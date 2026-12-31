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

The sky, orbital sculptures and spectrum respond to sound as soon as VR starts. The curved artwork and rear gallery appear once their shaders finish compiling in the background. Leaving **Look for Headset** checked lets Psykadelia reuse that work on the same connected headset while the graphics device, eye resolution and format stay the same.

The same analysis thread feeds the scene clock, both eyes and Philips Hue. The VR worker takes one live snapshot per rendered frame. It draws the current artwork into a shared material, displaces a curved relief, and builds spectrum-driven forms around the listener. A catalogue assigns 12 families of shapes to scenes, spectroscopes and Specials. Scenes with rigged meshes also exhibit the original animated sculpture behind the listener. The compositor receives the runtime’s predicted poses and asymmetric fields of view.

The design follows [W3C XR accessibility guidance](https://www.w3.org/TR/xaur/) on vestibular and photosensitivity triggers. There is no virtual locomotion, forced head rotation or camera recoil. The horizon remains level, nearby objects fade, and invalid tracking suppresses rendering. Windows **Settings → Accessibility → Visual effects → Animation effects** can be switched off to reduce movement. Bright patterns and rapid musical changes remain possible. Start with short seated sessions, keep the headset boundary enabled and stop immediately if you feel dizzy or uncomfortable.

## Verification before release

Headless tests check geometry and rendering. They cannot establish headset comfort, Link latency or native refresh performance. Run these checks on Windows before distributing the feature.

- Test the same executable with no runtime, a disconnected headset, USB Link and Air Link. Check the toolbar at multiple display scales. Verify manual exit, reconnect, cancellation during startup, sleep, tracking loss and quitting from VR.
- Play through scene and Special changes with Hue active. Toggle mirroring, minimize, resize and open a menu. Check that head tracking continues, the same song position and scene return on exit, and lighting stays in sync.
- From a stationary seated position, turn through 360°, lean, look up and down and try both forms of recentering. Check for double vision, jumps, shimmer, peripheral motion and highlights. Repeat with reduced motion.
- On an RTX 3060-class system, target 72 Hz first. Launch with `--diagnostics` to see submitted stereo pairs per second, image scale and dropped audio samples on the desktop. Use the runtime’s timing overlay to check CPU and GPU times, dropped frames and reprojection over sustained playback, with and without mirroring. Try 90 Hz only with headroom. The runtime owns refresh. The renderer adjusts the submitted image area after missed periods and restores detail gradually.
- For headless checks, run the ignored Rust library tests `immersion::review::stereo` and `immersion::review::all_designs` separately with a working graphics backend. The [review skill](../.agents/skills/kbb-psykadelia/SKILL.md) describes the private stereo player.
- On Windows, the ignored library test `immersion::review::dx12_first_frame` checks both eyes before and after the artwork loads. The ignored Windows binary test `immersion::headset_start_and_close` requires a connected, tracked headset. It uses synthetic input and checks shutdown during compilation.
