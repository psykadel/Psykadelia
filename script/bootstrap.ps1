. "$PSScriptRoot\env.ps1"
if (-not (Test-Path -LiteralPath $rustup)) {
    New-Item -ItemType Directory -Path $tools -Force | Out-Null
    $installer = Join-Path $tools 'rustup-init.exe'
    $url = 'https://static.rust-lang.org/rustup/archive/1.29.3/x86_64-pc-windows-msvc/rustup-init.exe'
    curl.exe --proto '=https' --proto-redir '=https' -fsSL $url -o $installer
    if ($LASTEXITCODE -or (Get-FileHash $installer).Hash -ne '38027d51d69a5d05493627a0634dbea52d6cd793c8f072d2373d3f4163eec7db') {
        throw 'Could not verify rustup-init.exe'
    }
    & $installer -y --no-modify-path --profile minimal --default-toolchain none
    if ($LASTEXITCODE) { throw 'Could not install local rustup' }
}
& $rustup toolchain install $env:RUSTUP_TOOLCHAIN --profile minimal --no-self-update
if ($LASTEXITCODE) { throw 'Could not install the Rust toolchain' }
Invoke-PsykadeliaCargo fetch --manifest-path $manifest --target x86_64-pc-windows-msvc --locked
