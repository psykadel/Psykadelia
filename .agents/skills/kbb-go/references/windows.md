# Windows 11 x64

Use native PowerShell, the Visual Studio C++ tools and Windows SDK. Set `$helper` to the absolute path of [WindowsApp.ps1](../scripts/WindowsApp.ps1), `$tag` to `vX.Y.Z` and `$zip` to `Psykadelia-$tag-Windows-x64.zip` in a fresh output directory. Clear `TIDE_SHADER_DIR` for builds and tests.

## Build from the pinned commit

Export the commit to a fresh directory. In **that export only**, set the `tide` package version in `engine/Cargo.toml` and its matching package entry in `engine/Cargo.lock` to `X.Y.Z`. Set `assemblyIdentity` in `Resources/windows.manifest` to `X.Y.Z.0`. The Windows resource compiler takes both product and file versions from Cargo. Preserve every dependency version and checksum. Never stamp the working checkout.

Run from the export root. Use `script\bootstrap.ps1` for the pinned local toolchain if needed. Require each suite to run its expected tests and pass. The window suite uses a hidden Win32 window and synthetic audio. The loopback suite prepares WASAPI without starting capture.

```powershell
$ErrorActionPreference = 'Stop'
$env:TIDE_SHADER_DIR = $null
foreach ($suite in 'standard','music','graphics','expression','transitions','motion','window','loopback') {
    .\script\test.ps1 -Suite $suite
    if ($LASTEXITCODE) { throw "Failed $suite" }
}
.\script\build_and_run.ps1 -BuildOnly
if ($LASTEXITCODE) { throw 'Build failed' }
$folder = Join-Path $PWD 'dist\Psykadelia-Windows-x64'
```

## Package and check

- Windows releases may be unsigned for either public or private repositories. For an unsigned executable use `$signatureOptions = @{ AllowUnsigned = $true }` with the helper and omit `--signed` from the GitHub verifier. Confirm the status is `NotSigned` and include the warning below.
- For signed builds use `$signatureOptions = @{}`. Verify the expected publisher, certificate chain, timestamp and valid Authenticode signature on the extracted executable before using `--signed` on every GitHub verifier call. Reject invalid or untrusted signatures. Never expose signing credentials or disable Windows security checks.
- Compare the license, third-party notices and Rust library notices against the source and pinned toolchain. Inspect the complete payload for local paths (including UTF-16 strings), debug artifacts, device details, credentials and recordings.

Create and verify the portable ZIP. The helper checks the exact four files, x64 executable, product identity, version, signature and extracted bytes.

```powershell
& $helper -Tag $tag -Zip $zip -PackageFrom $folder @signatureOptions
```

For reuse, set `$hash` to the downloaded ZIP's SHA-256 and verify without installing.

```powershell
& $helper -Tag $tag -Zip $zip -Sha256 $hash @signatureOptions
```

Smoke-test a new package before publication. For a reused package wait until `--reuse ID` verifies the download. Extract the checked ZIP into an empty test directory. Launch only the extracted `Psykadelia-Windows-x64\Psykadelia.exe` with `--synthetic --diagnostics` and confirm active rendering and advancing audio frames. Close the test instance normally. Record SHA-256 and size. Never ship the whole `dist` tree.

## Release notes

Publish the tested ZIP's full SHA-256 in the notes. Include the second bullet for every unsigned Windows build, including additions to a live release.

- **Windows 11 x64** — Extract the ZIP and open `Psykadelia.exe` in the extracted folder.
- **Unsigned Windows build** — Microsoft Defender SmartScreen may warn when opening the app. Check the ZIP's SHA-256 before running it.

## Install after publication or reuse verification

Install or update `C:\Program Files\Psykadelia\Psykadelia.exe`. Run the helper from a normal 64-bit PowerShell session with access to the real installation. Use the SHA-256 printed by the successful GitHub check as `$hash`. Keep the same signature options as above.

```powershell
& $helper -Tag $tag -Zip $zip -Sha256 $hash -Install @signatureOptions
```

The helper skips identical copies before requesting administrator access. For a change, it requests Windows elevation for the install step, verifies the ZIP again, refuses unrelated folders and downgrades, asks the installed app to quit normally and keeps a rollback copy until verification succeeds. The original session reopens the app only if it was running. If elevation is declined or unavailable, report the local failure and leave the release intact. Never fall back to a per-user folder, force-quit or remove an installation to bypass a check.
