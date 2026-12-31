# Psykadelia

A psychedelic music visualizer for Mac and Windows. Each stereo channel draws its own trail of light. During continuous playback, you’ll see all 234 scenes before one repeats.

**Download** · [Windows & macOS v2.12.0](https://github.com/psykadel/Psykadelia/releases/tag/v2.12.0)

[![A singer shaping a ribbon of light, silver discs on a mountain lake, glowing loops between planets and a track cyclist](docs/screenshots.jpg)](docs/gallery.jpg)

[See all 234 scenes](docs/gallery.jpg) · [Explore 80 Specials](docs/specials.md) · [Compare musical responses](docs/response.jpg)

## Install

**Windows 11 x64** — Download the Windows ZIP, check its SHA-256 against the release notes, then extract it and open `Psykadelia.exe`. SmartScreen may warn about unsigned builds. No extra audio driver is needed.

**macOS 14.2 or later** — Open the latest `.dmg`, drag Psykadelia into **Applications**, then open the app.

If macOS says it can’t verify Psykadelia, continue only if you trust the download (you can trust it - says this random dude on the Internet). Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. [More about this warning](https://support.apple.com/en-us/102445)

## Play

Play music and click **Enable System Audio**. On Mac, grant access when prompted. Psykadelia follows your default playback device unless you choose another output under **System Audio**.

For live music, choose **System Audio → Listen to the Room** and allow microphone access. Uncheck **Listen to the Room** under **Microphone** to switch back. The microphone starts off each launch.

Audio stays in memory and is never recorded. Protected audio and exclusive playback may be unavailable.

Double-click for full screen and press **Esc** to exit. On Windows, **F11** also toggles full screen. To launch full screen, use `.\Psykadelia.exe -fullscreen` on Windows or `open -a Psykadelia --args -fullscreen` on Mac.

### Visuals

The spectroscope cycles through a flowing mesh and 30 other designs. Bass expands silver discs, stereo sound twists glowing lines and a music box spins recent notes around its cylinder.

Psykadelia follows your system’s motion settings. Turn on **Reduce Motion** on macOS or turn off **Animation effects** on Windows to keep the mesh and one scene on screen and hide the stereo trails.

Occasionally, a **Special** fills the screen between scenes. In the latest source build, watch starlings take flight from vibrating wires or see a voxel frog’s throat swell with the bass. All 80 [Specials](docs/specials.md) play before one repeats.

### Immersion on Windows 11 x64

The [experimental VR feature](docs/immersion.md) is in the source build. For Quest 3, set Meta Quest Link as the active OpenXR runtime and start wired Link or Air Link. With audio enabled, check **Immersion → Look for Headset**. Psykadelia waits quietly until the headset is ready. The checkbox resets when you quit.

The three-minute VR demo pairs five scenes with five spectroscopes and closes with the Chladni Special. The pairings change on every pass. Lean toward the nearby notes to part them, or look up and down for distant patterns that follow the music. Start seated with **Gentle Drift** off. Use **N** for the next VR scene, **Ctrl+R** to recenter and **Mirror to Display** to show the left eye. Uncheck **Look for Headset** or press **Esc** in VR to return to the desktop and stop scanning. The music, desktop sequence and Hue session continue through the switch. Stop if you feel uncomfortable.

### Philips Hue

On the same network as your Bridge, click **Hue**, press the Bridge’s link button when prompted and choose an Entertainment area. Psykadelia remembers your settings and tries to reconnect when audio starts. Choose **Off** to stay disconnected. Quitting or 30 seconds of silence releases the lights.

**Spatial Accents** adds waves and trails that follow the lights. Choose **Off**, **Low** (default), **Medium**, **High** or **Always**. Intensity defaults to **Medium**. **Cap Brightness** limits output to 25%.

## Build

Run from the project folder. Both scripts install Rust locally.

- **Windows** — Install Visual Studio 2022 Build Tools with **Desktop development with C++**, **C++ CMake tools for Windows** and a Windows SDK. Run `.\script\build_and_run.ps1` in PowerShell. Add `-BuildOnly` to build without launching.
- **Mac** — On Apple silicon with Xcode installed, run `./script/build_and_run.sh`. Add `--build` to build without launching.

After dependency changes, refresh the offline cache with `.\script\bootstrap.ps1` on Windows or `./script/bootstrap.sh` on Mac.

## License

[MIT](LICENSE)
