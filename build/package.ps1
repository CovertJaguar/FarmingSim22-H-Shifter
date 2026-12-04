# Builds the distributable mod zip.
#
# The mod itself lives at the repository root (modDesc.xml + scripts), so FS22 can load the
# working copy directly. This script checks that, runs the tests, and packs only the files the
# game needs into dist\F22_HShifter_<version>.zip.
#
#   powershell -ExecutionPolicy Bypass -File .\build\package.ps1
#   powershell -ExecutionPolicy Bypass -File .\build\package.ps1 -SkipTests -OutputDir D:\out

[CmdletBinding()]
param(
    [string]$OutputDir,
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root = Split-Path -Parent $PSScriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $root 'dist' }

# --- read and validate modDesc ------------------------------------------------------------
$modDescPath = Join-Path $root 'modDesc.xml'
if (-not (Test-Path $modDescPath)) { throw "modDesc.xml not found at $modDescPath." }

[xml]$modDesc = Get-Content $modDescPath -Raw
$version = [string]$modDesc.modDesc.version
$title = [string]$modDesc.modDesc.title.en
$iconName = [string]$modDesc.modDesc.iconFilename

if (-not $version) { throw 'modDesc.xml has no <version>.' }
if ($version -notmatch '^\d+\.\d+\.\d+\.\d+$') {
    throw "Version '$version' is not in FS22's x.y.z.w form."
}

# --- collect the files the game needs -----------------------------------------------------
$files = [System.Collections.Generic.List[string]]::new()
$files.Add('modDesc.xml')

if ($iconName) {
    if (-not (Test-Path (Join-Path $root $iconName))) {
        throw "modDesc.xml references $iconName but the file is missing."
    }
    $files.Add($iconName)
}

$scripts = @(Get-ChildItem (Join-Path $root 'scripts') -File -Filter '*.lua' -ErrorAction SilentlyContinue)
if ($scripts.Count -eq 0) { throw 'No Lua files found in scripts\.' }
foreach ($script in $scripts) { $files.Add("scripts/$($script.Name)") }

# --- tests ---------------------------------------------------------------------------------
if (-not $SkipTests) {
    & (Join-Path $PSScriptRoot '..\tests\run-tests.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'Tests failed; not packaging.' }
}

# --- pack ----------------------------------------------------------------------------------
New-Item -ItemType Directory -Force $OutputDir | Out-Null
$zipPath = Join-Path $OutputDir "F22_HShifter_$version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

# Entries are written with forward slashes explicitly: Windows PowerShell's zip helpers use
# backslashes, which not every tool that reads FS22 mods handles.
$zipStream = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::Create)
$archive = New-Object System.IO.Compression.ZipArchive(
    $zipStream, [System.IO.Compression.ZipArchiveMode]::Create, $true)
try {
    foreach ($file in $files) {
        $source = Join-Path $root $file
        $entry = $file -replace '\\', '/'
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive, $source, $entry, [System.IO.Compression.CompressionLevel]::Optimal)
    }
}
finally {
    $archive.Dispose()
    $zipStream.Dispose()
}

# --- verify --------------------------------------------------------------------------------
$check = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $entries = @($check.Entries | ForEach-Object { $_.FullName })
}
finally { $check.Dispose() }

if ($entries -notcontains 'modDesc.xml') {
    throw 'Packaged zip has no modDesc.xml at its root; FS22 will not load it.'
}

$unwanted = @($entries | Where-Object { $_ -match '^(\.git|tests|build|dist)/|\.(md|ps1|js|json)$' })
if ($unwanted.Count -gt 0) {
    throw "Packaged zip contains development files: $($unwanted -join ', ')"
}

foreach ($file in $files) {
    if ($entries -notcontains $file) { throw "Packaged zip is missing $file." }
}

$zip = Get-Item $zipPath
$hash = (Get-FileHash $zipPath -Algorithm SHA256).Hash

Write-Host ''
Write-Host "Built $title $version"
Write-Host "  zip    $($zip.FullName)"
Write-Host "  size   $([math]::Round($zip.Length / 1KB, 1)) KB"
Write-Host "  sha256 $hash"
Write-Host "  files  $($files -join ', ')"
Write-Host ''
Write-Host 'Install: copy the zip into the FS22 mods folder. Do not keep an unpacked copy of'
Write-Host 'the mod folder next to it, or FS22 will list the mod twice.'
