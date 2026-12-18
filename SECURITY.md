# Security

Please report vulnerabilities privately through [GitHub Security Advisories](https://github.com/psykadel/Psykadelia/security/advisories/new). If private reporting is unavailable, open an issue asking for a private contact without including vulnerability details.

Include the Psykadelia version or commit, operating system version and steps to reproduce with a synthetic signal. Please omit recordings, private paths, device identifiers and credentials.

Psykadelia analyzes the selected playback output, which can include calls and notifications. **Listen to the Room** switches to the default microphone, which can pick up nearby conversations. Audio is processed locally in memory and never recorded to disk or sent over the network. Choose an output to stop microphone capture, or quit to stop all capture.

The app remembers system audio activation and the selected output. Microphone use requires an explicit choice each launch. Windows stores output preferences in the current user’s registry. Manage microphone access in **Settings → Privacy & security → Microphone**. On Mac, use **System Settings → Privacy & Security** and choose **Microphone** or **Screen & System Audio Recording**.

## Optional Philips Hue sync

Clicking **Hue** starts local mDNS discovery. Pairing requires the physical bridge button and registers Psykadelia on the bridge. The app verifies the bridge certificate and identity over HTTPS. It stores the pairing keys and preferences in Windows Credential Manager or macOS Keychain. Keep those keys private. Copying the portable folder does not transfer them.

Picking an existing Entertainment area temporarily gives Psykadelia control of its lights. The app reads area membership and channel positions, requests start and stop for its own stream, and sends color and brightness over encrypted DTLS. Audio and screen content stay on the computer. Psykadelia has no commands for changing rooms, scenes, automations, area layouts or bridge settings. These limits are enforced by the app. Treat an application key as sensitive bridge access.

Lighting starts off. Use **Hue → Off** to release the area. The Hue app’s existing end-of-sync settings determine how lights behave afterward. Use the Hue app to manage areas and revoke access. Synthetic mode never connects to Hue.
