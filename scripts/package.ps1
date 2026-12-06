# Builds the release zip for CurseForge / Wago / WoWInterface.
# The zip must contain the PerilWatch folder at its root.
# Usage (PowerShell, from the perilwatch folder): .\scripts\package.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $root "addon\PerilWatch"
$toc = Get-Content (Join-Path $addon "PerilWatch.toc")
$version = ($toc | Where-Object { $_ -match "^## Version:" }) -replace "^## Version:\s*", ""
$core = Get-Content (Join-Path $addon "Core.lua") -Raw
if ($core -notmatch "PW.VERSION = `"$([regex]::Escape($version))`"") {
  throw "Version mismatch: PerilWatch.toc says $version but Core.lua PW.VERSION differs. Update both."
}
$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "PerilWatch-$version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
# Build the zip by hand: Compress-Archive in Windows PowerShell 5.1 writes "\" in entry
# names, which some unpackers (and CurseForge processing) mishandle.
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open($zip, "Create")
try {
  Get-ChildItem $addon -Recurse -File | ForEach-Object {
    $rel = "PerilWatch/" + $_.FullName.Substring($addon.Length + 1).Replace("\", "/")
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $rel) | Out-Null
  }
} finally {
  $archive.Dispose()
}
Write-Host "Created $zip"
