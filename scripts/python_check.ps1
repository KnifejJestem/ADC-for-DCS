<# 
.SYNOPSIS
    Find and validate Python 3.5+ installation on Windows.

.DESCRIPTION
    Searches for Python in PATH (python, python3, py -3), validates version >= 3.5,
    and verifies required standard library modules are available.

.OUTPUTS
    Returns a hashtable with Command and Version properties, or exits with error.
#>

param(
    [switch]$Quiet
)

$ErrorActionPreference = "Stop"

function Find-Python {
    # Try python/python3 first (standard)
    $candidates = @("python", "python3")
    foreach ($cmd in $candidates) {
        try {
            $versionOutput = & $cmd --version 2>$null
            if ($versionOutput -match "Python (\d+)\.(\d+)") {
                $major = [int]$matches[1]
                $minor = [int]$matches[2]
                if ($major -ge 3 -and $minor -ge 5) {
                    return @{ Command = $cmd; Version = $versionOutput.Trim() }
                }
            }
        } catch { }
    }
    
    # Try Windows py launcher - get latest Python 3.x
    try {
        $pyVersions = & py -0 2>&1
        if ($pyVersions -match "-V:(\d+)\.(\d+)") {
            # py -0 lists available versions, parse for latest 3.x
            $versions = $pyVersions | Select-String "-V:3\.\d+" | ForEach-Object { $_.Matches.Groups[0].Value -replace "-V:", "" }
            if ($versions) {
                $latest = $versions | Sort-Object { [version]$_ } | Select-Object -Last 1
                $cmd = "py -$latest"
                $versionOutput = & py -$latest --version 2>&1
                if ($versionOutput -match "Python (\d+)\.(\d+)") {
                    $major = [int]$matches[1]
                    $minor = [int]$matches[2]
                    if ($major -ge 3 -and $minor -ge 5) {
                        return @{ Command = $cmd; Version = $versionOutput.Trim() }
                    }
                }
            }
        }
    } catch { }
    
    # Fallback: try py -3 (requests any Python 3.x)
    try {
        $versionOutput = & py -3 --version 2>&1
        if ($versionOutput -match "Python (\d+)\.(\d+)") {
            $major = [int]$matches[1]
            $minor = [int]$matches[2]
            if ($major -ge 3 -and $minor -ge 5) {
                return @{ Command = "py -3"; Version = $versionOutput.Trim() }
            }
        }
    } catch { }
    
    return $null
}

$python = Find-Python

if (-not $python) {
    if (-not $Quiet) {
        Write-Error "Python 3.5+ not found in PATH."
        Write-Host "Install from: https://python.org/downloads/ or Microsoft Store"
    }
    exit 1
}

# Verify standard library modules
# Split command and args for py launcher (e.g., "py -3" -> "py", "-3")
$cmdParts = $python.Command -split ' '
$pythonExe = $cmdParts[0]
$pythonArgs = $cmdParts[1..($cmdParts.Count - 1)]

$requiredModules = @(
    "argparse", "hashlib", "json", "os", "shutil", 
    "sys", "tempfile", "zipfile", "pathlib", "typing"
)
$missing = @()
foreach ($mod in $requiredModules) {
    try { 
        & $pythonExe $pythonArgs -c "import $mod" 2>$null 
    } catch { 
        $missing += $mod 
    }
}

if ($missing) {
    if (-not $Quiet) {
        Write-Error "Missing standard library modules: $($missing -join ', ')"
        Write-Host "Reinstall Python to restore standard library."
    }
    exit 1
}

if (-not $Quiet) {
    Write-Host "Found: $($python.Version) using command: $($python.Command)"
}

# Output for consumption by other scripts
$python