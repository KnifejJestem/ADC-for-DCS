<# 
.SYNOPSIS
    Configure Git filters for DCS .miz files on Windows.

.DESCRIPTION
    Sets up clean/smudge filters and diff textconv for .miz files using miz_tool.py.
    Run once per repository clone.

.EXAMPLE
    .\scripts\setup_git_filters.ps1
#>

$ErrorActionPreference = "Stop"

# Import Python detection
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$pythonCheck = Join-Path $scriptDir "python_check.ps1"

if (-not (Test-Path $pythonCheck)) {
    Write-Error "python_check.ps1 not found at $pythonCheck"
    exit 1
}

$python = & $pythonCheck
if ($LASTEXITCODE -ne 0) { exit 1 }

# Get repository root
try {
    $repoRoot = git rev-parse --show-toplevel
} catch {
    Write-Error "Not inside a Git repository. Run from within the ADC-for-DCS repo."
    exit 1
}

$toolPath = Join-Path $repoRoot "scripts\miz_tool.py"

Write-Host "Setting up Git filters for .miz files..."
Write-Host "Repository: $repoRoot"
Write-Host "Tool: $toolPath"

if (-not (Test-Path $toolPath)) {
    Write-Error "miz_tool.py not found at $toolPath"
    exit 1
}

# Configure Git filters using the detected Python command
# Use relative path from repo root (works cross-platform)
$relToolPath = "scripts/miz_tool.py"
$cmdParts = $python.Command -split ' '
$pythonExe = $cmdParts[0]
$pythonArgs = $cmdParts[1..($cmdParts.Count - 1)] -join ' '
$pythonCmd = "$pythonExe $pythonArgs $relToolPath"

git config filter.miz.clean "$pythonCmd clean %f"
git config filter.miz.smudge "$pythonCmd smudge %f"
git config diff.miz.textconv "$pythonCmd diff"

Write-Host "`n[OK] Git filters configured:"
Write-Host "  filter.miz.clean  = $pythonCmd clean %f"
Write-Host "  filter.miz.smudge = $pythonCmd smudge %f"
Write-Host "  diff.miz.textconv = $pythonCmd diff"
Write-Host ""
Write-Host "Usage:"
Write-Host "  git add mission.miz        # Auto-unpacks to mission_unpacked/"
Write-Host "  git commit                 # Commits unpacked directory"
Write-Host "  git checkout mission.miz   # Auto-repacks from mission_unpacked/"
Write-Host "  git diff mission.miz       # Shows readable mission file diffs"
Write-Host ""
Write-Host "Manual commands:"
Write-Host "  $pythonCmd unpack mission.miz"
Write-Host "  $pythonCmd repack mission_unpacked/"
Write-Host "  $pythonCmd status mission.miz"