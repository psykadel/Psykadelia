param([switch]$BuildOnly, [switch]$Synthetic, [switch]$Diagnostics, [switch]$Fullscreen)
. "$PSScriptRoot\env.ps1"
if (-not (Test-Path -LiteralPath $cargo)) { & "$PSScriptRoot\bootstrap.ps1" }
$originalVersion = $env:PSYKADELIA_VERSION
try {
    if (-not $originalVersion -and (Test-Path "$root\.git") -and (Get-Command git -ErrorAction SilentlyContinue)) {
        $localTag = git -C $root describe --tags --match 'v[0-9]*.[0-9]*.[0-9]*' --exclude '*-*' --exclude '*+*' --abbrev=0 --always
        if ($localTag -match '^v([0-9]+\.[0-9]+\.[0-9]+)$') { $env:PSYKADELIA_VERSION = $Matches[1] }
    }
    Invoke-PsykadeliaCargo build --manifest-path $manifest --release --locked --offline --features windows-app --bin Psykadelia
} finally {
    $env:PSYKADELIA_VERSION = $originalVersion
}

$folder = Join-Path $root 'dist\Psykadelia-Windows-x64'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$exe = Join-Path $folder 'Psykadelia.exe'
Copy-Item -LiteralPath "$root\engine\target\release\Psykadelia.exe" -Destination $exe -Force
Copy-Item -LiteralPath "$root\LICENSE" -Destination "$folder\LICENSE.txt" -Force
Copy-Item -LiteralPath "$root\THIRD_PARTY_NOTICES.txt" -Destination $folder -Force
$sysroot = & $env:RUSTC --print sysroot
if ($LASTEXITCODE) { throw 'Unable to locate Rust library notices' }
Copy-Item -LiteralPath "$sysroot\share\doc\rust\COPYRIGHT-library.html" -Destination "$folder\Rust-Library.html" -Force
Write-Output $exe
if (-not $BuildOnly) {
    $options = @()
    if ($Synthetic) { $options += '--synthetic' }
    if ($Diagnostics) { $options += '--diagnostics' }
    if ($Fullscreen) { $options += '--fullscreen' }
    & $exe @options
}
