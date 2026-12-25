#==============================================================================
# pack_miz.ps1 - Build mission.miz from the l10n/ directory
#==============================================================================
# This script packs the l10n/ folder contents into a mission.miz file.
# A .miz is just a ZIP archive with DCS mission files inside.
#
# Usage:
#   Right-click pack_miz.ps1 → "Run with PowerShell"
#   Or: powershell -ExecutionPolicy Bypass -File pack_miz.ps1
#
# Output: mission.miz in the same folder as this script
#==============================================================================

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$sourceDir = Join-Path $scriptDir "l10n"
$outputMiz = Join-Path $scriptDir "mission.miz"

# Remove old .miz if it exists
if (Test-Path $outputMiz) {
    Remove-Item $outputMiz -Force
    Write-Host "Removed old mission.miz"
}

# Check source directory exists
if (-not (Test-Path $sourceDir)) {
    Write-Error "Source directory not found: $sourceDir"
    exit 1
}

# Create a temporary build directory with proper structure:
#   .miz_build/l10n/DEFAULT/init.lua
#   .miz_build/l10n/DEFAULT/...
# This ensures the archive contains l10n/ at the root
$buildDir = Join-Path $scriptDir ".miz_build"

if (Test-Path $buildDir) { Remove-Item $buildDir -Recurse -Force }
New-Item -ItemType Directory -Path $buildDir -Force | Out-Null

# Copy l10n/ folder INTO build dir (so archive gets l10n/ at root)
Copy-Item -Path $sourceDir -Destination $buildDir -Recurse -Force

# Create temporary .zip from build directory
# (PowerShell's Compress-Archive only supports .zip extension)
$tempZip = Join-Path $scriptDir "temp_miz.zip"
if (Test-Path $tempZip) { Remove-Item $tempZip -Force }

# Compress the l10n/ folder from inside build dir
# This produces archive with l10n/DEFAULT/init.lua at root
Push-Location $buildDir
Compress-Archive -Path "l10n" -DestinationPath $tempZip -Force
Pop-Location

# Clean up build directory
Remove-Item $buildDir -Recurse -Force

# Rename .zip to .miz
Move-Item -Path $tempZip -Destination $outputMiz -Force

Write-Host ""
Write-Host "=============================================="
Write-Host "  mission.miz created successfully!"
Write-Host "=============================================="
Write-Host "  Output: $outputMiz"
Write-Host ""
Write-Host "Installation:"
Write-Host "  1. Copy mission.miz to your DCS missions folder"
Write-Host "     (e.g., C:\Users\<you>\Saved Games\DCS\Missions\ or server directory)"
Write-Host "  2. Load mission.miz in DCS server dashboard or mission editor"
Write-Host "  3. The debug tools and frontline system auto-load after ~15 seconds"
Write-Host ""
Write-Host "Access via F10 Radio Menu -> Debug Tools -> Dynamic Frontline"
Write-Host "=============================================="