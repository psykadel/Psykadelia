# Psykadelia

A psychedelic music visualizer for Mac and Windows. The left and right channels draw trails of light. During continuous playback, your music takes you through all 234 scenes before one returns.

[All releases](https://github.com/psykadel/Psykadelia/releases) (Windows and macOS release separately)

[![A singer shaping a ribbon of light, silver discs on a mountain lake, glowing loops between planets and a track cyclist](docs/screenshots.jpg)](Verification/Loom/gallery.jpg)

[See all 234 scenes](Verification/Loom/gallery.jpg) · [Compare musical responses](Verification/Loom/response.jpg)

## Install

**Windows 11 x64** — Download the Windows ZIP from the release page, extract it and open `Psykadelia.exe`. No extra audio driver is needed. SmartScreen may warn about unsigned builds. Check the ZIP’s SHA-256 against the release notes.

**macOS 14.2 or later** — Download the latest `.dmg` from [all releases](https://github.com/psykadel/Psykadelia/releases). Open it, drag Psykadelia into **Applications**, then open the app.

If macOS says it can’t verify Psykadelia, continue only if you trust the download (you can trust it - says this random dude on the Internet). Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. [More about this warning](https://support.apple.com/en-us/102445)

## Play

Click **Enable System Audio** once. On Mac, allow access when macOS asks. Psykadelia remembers your choice and follows the default playback device. Use **System Audio** to choose a specific output.

For live music, choose **System Audio → Listen to the Room** and allow microphone access if prompted. The button changes to **Microphone**. Uncheck **Listen to the Room** to return to your previous source. The microphone starts off each launch.

**Philips Hue** is optional. Click **Hue** on the same network as your Bridge, press its link button when prompted, then select an existing Entertainment area. Psykadelia remembers your area and lighting settings and tries to reconnect when audio capture starts on the next launch. Choose **Off** to stop syncing and stay off. Quitting or 30 seconds of silence releases the lights without forgetting your choice.

Hue defaults to **Spatial Accents Low** and **Medium** intensity. During each sequence, waves bend the image and leave trails that follow the lights. Choose **Spatial Accents Always** for continuous sequences or **Spatial Accents Off** for regular lighting. **Cap Brightness** limits Hue output to 25%.

Play music. Double-click for full screen and press **Esc** to return. On Windows, **F11** also toggles full screen.

The spectroscope alternates between a flowing mesh and 30 other designs. Bass expands silver discs, stereo sound twists glowing lines and a music box carries recent notes around its cylinder. After the opening, each design usually holds for about 20 seconds and fades over two seconds. **Reduce Motion** keeps the mesh and one scene on screen and hides the stereo trails.

An occasional **Special** takes over the screen between scenes. The first, [*Ligature*](docs/ligature.png), is a 3D fighting fish made of ASCII. Its tail carries 128 bands of sound, with bass along the bottom and treble at the top. Recent notes drift away as loose letters.

With one Special, expect about one in 1,320 appearances. The share grows to 20% when there are as many Specials as scenes and alternate spectroscopes combined.

To start in full screen, run `.\Psykadelia.exe -fullscreen` on Windows or `open -a Psykadelia --args -fullscreen` on Mac.

Audio stays in memory. Psykadelia never saves recordings. Protected audio and exclusive playback may be unavailable.

## Build

**Windows** — Install Visual Studio 2022 Build Tools with Desktop development with C++ and a Windows SDK. From PowerShell in the project folder, run

```powershell
.\script\build_and_run.ps1
```

Use `-BuildOnly` to create `dist\Psykadelia-Windows-x64` without launching. Run `.\script\test.ps1` for silent tests.

**Mac** — On Apple silicon with Xcode installed, run

```sh
./script/build_and_run.sh
```

Both builds download Rust into the project. After dependency changes, run `./script/bootstrap.sh` on Mac or `.\script\bootstrap.ps1` on Windows to refresh the offline cache. The Mac build opens `dist/Psykadelia.app`. Run `./script/test.sh` for silent tests.

On Mac or Linux with FFmpeg installed, preview *Ligature* during 35 seconds of the built-in stereo score *Heliotrope*. This seed brings the Special in at the first scene change.

```sh
SCORE=2 OPENING=207 SHUFFLE_SEED=1475 WIDTH=1280 HEIGHT=800 START_FRAME=600 END_FRAME=2700 ./script/replay.sh preview movie
```

The movie appears in `Verification/Loom/preview.mp4`. Add `SPECIAL=Ligature` to hold the fish on screen for the entire clip.

## License

[MIT](LICENSE)
