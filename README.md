# Psykadelia

A psychedelic music visualizer for Mac and Windows. Your music shapes 138 scenes and draws trails of light from the left and right audio channels.

[All releases](https://github.com/psykadel/Psykadelia/releases) (Windows and macOS release separately)

[![A singer, a winged scarab, flowing dunes and a breaking wave](docs/screenshots.jpg)](Verification/Loom/gallery.jpg)

[See all 138 scenes](Verification/Loom/gallery.jpg) · [Compare musical responses](Verification/Loom/response.jpg)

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

Right-click the picture to choose a mode, or hold **⌘** on Mac or **Ctrl** on Windows and press a number.

| Key | Mode | What you’ll see |
| --- | --- | --- |
| 5 | Scene Only | The original scenes and their live spectrum |
| 6 | Wave Duet (default) | Stereo trails pick up the scene’s colors and fade into shadow |
| 7 | Wave Solo | The two channels draw interlocking rings, spirals and bowed strings |

Kicks push the trails outwards and snares split their reflections. Turn off **Long Trails** for shorter echoes. **Reduce Motion** turns off the waves and keeps one scene on screen.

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

For a silent preview on Mac or Linux with FFmpeg installed, run `WAVES=2 WIDTH=640 HEIGHT=400 START_FRAME=540 END_FRAME=780 ./script/replay.sh solo movie`. Set `WAVES` to `0` for Scene Only or `1` for Wave Duet.

## License

[MIT](LICENSE)
