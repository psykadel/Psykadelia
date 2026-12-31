$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tools = Join-Path $root '.tools\windows'
$env:CARGO_HOME = Join-Path $tools 'cargo'
$env:RUSTUP_HOME = Join-Path $tools 'rustup'
$env:RUSTUP_TOOLCHAIN = '1.100.1'
$env:RUSTC = Join-Path $env:CARGO_HOME 'bin\rustc.exe'
$env:RUSTDOC = Join-Path $env:CARGO_HOME 'bin\rustdoc.exe'
$env:CARGO_ENCODED_RUSTFLAGS = "--remap-path-prefix=$root=." + [char]31 + '-Ctarget-feature=+crt-static'
$cargo = Join-Path $env:CARGO_HOME 'bin\cargo.exe'
$rustup = Join-Path $env:CARGO_HOME 'bin\rustup.exe'
$manifest = Join-Path $root 'engine\Cargo.toml'
function Invoke-PsykadeliaCargo {
    # The static Khronos loader target selects /MD in its CMake project.
    # CL reads _CL_ last. Match the executable's static CRT and restore
    # the caller's environment when the build finishes.
    $previousFlags = $env:_CL_
    try {
        $env:_CL_ = "$previousFlags /MT"
        & $cargo $args
        if ($LASTEXITCODE) { throw "Cargo failed ($LASTEXITCODE)" }
    } finally {
        $env:_CL_ = $previousFlags
    }
}
