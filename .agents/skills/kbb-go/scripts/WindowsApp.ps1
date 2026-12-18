# Create, check or install one native portable package. Only install after GitHub verification.
[CmdletBinding(DefaultParameterSetName='Verify')]
param(
    [Parameter(Mandatory)][ValidatePattern('^v\d+\.\d+\.\d+$')][string]$Tag,
    [Parameter(Mandatory)][string]$Zip,
    [Parameter(Mandatory,ParameterSetName='Package')][string]$PackageFrom,
    [Parameter(Mandatory,ParameterSetName='Verify')][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$Sha256,
    [Parameter(ParameterSetName='Verify')][switch]$Install,
    [switch]$AllowUnsigned
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$files = @('Psykadelia.exe','LICENSE.txt','THIRD_PARTY_NOTICES.txt','Rust-Library.html')
$prefix = 'Psykadelia-Windows-x64/'
$version = $Tag.Substring(1)
$Zip = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Zip)
if ([IO.Path]::GetFileName($Zip) -cne "Psykadelia-$Tag-Windows-x64.zip") { throw 'Wrong ZIP name' }

function Get-AppVersion([string]$Folder) {
    $root = Get-Item -Force -LiteralPath $Folder
    if (!$root.PSIsContainer -or $root.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Expected a regular application directory'
    }
    $items = @(Get-ChildItem -LiteralPath $Folder -Force)
    if ($items.Count -ne $files.Count) { throw 'Unexpected app folder contents' }
    foreach ($item in $items) {
        if ($item.PSIsContainer -or $item.Attributes -band [IO.FileAttributes]::ReparsePoint -or
            $item.Name -cnotin $files -or !$item.Length) { throw 'Unexpected application file' }
    }
    $exe = Join-Path $Folder 'Psykadelia.exe'
    $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
    if ($info.ProductName -cne 'Psykadelia' -or $info.OriginalFilename -cne 'Psykadelia.exe' -or
        $info.ProductVersion -notmatch '^\d+\.\d+\.\d+$' -or $info.FileVersion -cne $info.ProductVersion) {
        throw 'Unexpected executable identity or version'
    }
    return $info.ProductVersion
}

function Get-AppHashes([string]$Folder) {
    foreach ($name in $files) { (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $Folder $name)).Hash }
}

function Remove-StagingFolder([string]$Folder) {
    # Only ever remove the four known files from our unique staging or backup directory.
    foreach ($name in $files) { [IO.File]::Delete((Join-Path $Folder $name)) }
    [IO.Directory]::Delete($Folder)
}

if ($PackageFrom) {
    $PackageFrom = (Get-Item -LiteralPath $PackageFrom).FullName
    if ((Get-AppVersion $PackageFrom) -cne $version) { throw 'Build version differs from tag' }
    $archive = [IO.Compression.ZipFile]::Open($Zip, 'Create')
    try {
        foreach ($name in $files) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive, (Join-Path $PackageFrom $name), $prefix + $name) | Out-Null
        }
    } finally { $archive.Dispose() }
    $Sha256 = (Get-FileHash -LiteralPath $Zip).Hash
}

$installRoot = 'C:\Program Files'
$parent = [IO.Path]::GetTempPath()
if ($Install) {
    if (![Environment]::Is64BitProcess) { throw 'Use 64-bit PowerShell to install Psykadelia' }
    $principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    $elevated = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    # Compare in temp without UAC. Only the elevated install stages beside the destination.
    if ($elevated) { $parent = $installRoot }
}
$stage = Join-Path $parent ("Psykadelia-stage-" + [guid]::NewGuid())
$backup = Join-Path $parent ("Psykadelia-backup-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $stage | Out-Null
try {
    $archive = [IO.Compression.ZipFile]::OpenRead($Zip)
    try {
        if ((Get-FileHash -LiteralPath $Zip).Hash -ne $Sha256) { throw 'ZIP checksum changed' }
        if ($archive.Entries.Count -ne $files.Count) { throw 'Unexpected ZIP contents' }
        foreach ($name in $files) {
            $entry = $archive.GetEntry($prefix + $name)
            if (!$entry -or !$entry.Length -or $entry.Length -gt 256MB) { throw "Invalid ZIP entry for $name" }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $stage $name))
        }
    } finally { $archive.Dispose() }
    if ((Get-AppVersion $stage) -cne $version) { throw 'Packaged version differs from tag' }
    $exe = Join-Path $stage 'Psykadelia.exe'
    $bytes = [IO.File]::ReadAllBytes($exe)
    $pe = [BitConverter]::ToInt32($bytes, 60)
    if ([BitConverter]::ToUInt32($bytes, $pe) -ne 0x4550 -or
        [BitConverter]::ToUInt16($bytes, $pe + 4) -ne 0x8664) { throw 'Expected an x64 executable' }
    $status = (Get-AuthenticodeSignature -LiteralPath $exe).Status
    if ($status -ne 'Valid' -and !($AllowUnsigned -and $status -eq 'NotSigned')) {
        throw "Windows signature check failed ($status)"
    }
    $expected = (Get-AppHashes $stage) -join ','
    if ($PackageFrom -and ((Get-AppHashes $PackageFrom) -join ',') -ne $expected) {
        throw 'Extracted files differ from the build'
    }
    Write-Output "Verified $Tag  $status  SHA256 $Sha256"
    if (!$Install) { return }

    $dest = Join-Path $installRoot 'Psykadelia'
    $installed = Join-Path $dest 'Psykadelia.exe'
    $updating = Test-Path -LiteralPath $dest
    $running = @()
    if ($updating) {
        $current = Get-AppVersion $dest
        if ([version]$current -gt [version]$version) { throw "Keeping newer version $current" }
        $previous = (Get-AppHashes $dest) -join ','
        if ($previous -eq $expected) { Write-Output "Already current at $dest"; return }
        $running = @(Get-Process -Name Psykadelia -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -eq $installed })
    }
    if (!$elevated) {
        # Revalidate the same ZIP and hash in a clean elevated process. Reopen from this one.
        $shell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
        $arguments = @('-NoProfile', '-NonInteractive', '-File', ('"{0}"' -f $PSCommandPath),
            '-Tag', $Tag, '-Zip', ('"{0}"' -f $Zip), '-Sha256', $Sha256, '-Install')
        if ($AllowUnsigned) { $arguments += '-AllowUnsigned' }
        $child = Start-Process -FilePath $shell -ArgumentList $arguments -Verb RunAs -WindowStyle Hidden -Wait -PassThru
        if ($child.ExitCode -ne 0) { throw "Administrator install failed at $dest (exit $($child.ExitCode))" }
        if ((Get-AppVersion $dest) -cne $version -or ((Get-AppHashes $dest) -join ',') -ne $expected) {
            throw 'Installed files differ from the verified release'
        }
        Write-Output "Installed $Tag at $dest"
        if ($running.Count) { Start-Process -FilePath $installed }
        return
    }
    if ($updating) {
        foreach ($app in $running) {
            if (!$app.CloseMainWindow() -or !$app.WaitForExit(10000)) { throw 'Quit Psykadelia to update' }
        }
        if ((Get-AppVersion $dest) -cne $current -or ((Get-AppHashes $dest) -join ',') -ne $previous) {
            throw 'Installed copy changed during staging'
        }
        [IO.Directory]::Move($dest, $backup)
    }
    try {
        [IO.Directory]::Move($stage, $dest)
        try {
            if ((Get-AppVersion $dest) -cne $version -or ((Get-AppHashes $dest) -join ',') -ne $expected) {
                throw 'Installed files differ from the verified release'
            }
        } catch {
            [IO.Directory]::Move($dest, $stage)
            throw
        }
    } catch {
        if ($updating) {
            try { [IO.Directory]::Move($backup, $dest) }
            catch { throw "Rollback failed. Previous copy retained at $backup" }
        }
        throw
    }
    Write-Output "Installed $Tag at $dest"
    if ($updating) { Remove-StagingFolder $backup }
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-StagingFolder $stage }
}
