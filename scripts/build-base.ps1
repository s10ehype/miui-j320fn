#Requires -Version 5.1
# Windows launcher for the LineageOS 16.0 j3xnlte base build.
# Native Windows cannot build Android 9. This script runs build-base.sh in WSL2.

[CmdletBinding()]
param(
    [string]$BuildRoot = "",
    [int]$Jobs = 0,
    [switch]$SkipSync,
    [switch]$CheckOnly,
    [switch]$AllowLowDisk,
    [string]$Distro = "",
    [switch]$Help
)

function Show-Usage {
    Write-Host @"
Build the pinned LineageOS 16.0 j3xnlte base inside WSL2.

Usage (PowerShell):
  .\scripts\build-base.ps1 [-BuildRoot <path>] [-Jobs <n>] [-SkipSync] [-CheckOnly] [-AllowLowDisk] [-Distro <name>] [-Help]

Usage (Command Prompt):
  scripts\build-base.cmd [-BuildRoot <path>] [-Jobs <n>] [-SkipSync] [-CheckOnly] [-AllowLowDisk] [-Distro <name>]

Options:
  -BuildRoot <path>  Build tree and logs. Default inside WSL: ~/miui-j320fn-build.
                     A Windows path is converted with wslpath; a Linux path is passed as-is.
  -Jobs <n>          Parallel jobs. Default: nproc inside WSL.
  -SkipSync          Reuse an existing synced tree.
  -CheckOnly         Check host prerequisites and exit; no sync or build.
  -AllowLowDisk      Continue when free disk is below the script minimum.
  -Distro <name>     WSL distribution name. Default: the default WSL distribution.
  -Help              Show this help.

Native Windows cannot build Android 9. This wrapper requires WSL2 and runs
scripts/build-base.sh inside it.
"@
}

if ($Help) {
    Show-Usage
    exit 0
}

if ($Jobs -lt 0) {
    Write-Error "-Jobs must be 0 (use the default) or a positive integer."
    exit 1
}

if (-not ($env:OS -eq "Windows_NT")) {
    Write-Error "This wrapper is for Windows. On WSL2 or Linux run: bash scripts/build-base.sh"
    exit 1
}

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    Write-Error "wsl.exe was not found. Install WSL2 and a Linux distribution such as Ubuntu first. Native Windows cannot build Android 9."
    exit 1
}

$distroArgs = @()
if ($Distro) {
    $distroArgs = @("-d", $Distro)
}

$kernel = & wsl.exe @distroArgs -- uname -r 2>$null
if ($LASTEXITCODE -ne 0 -or -not $kernel) {
    Write-Error "Could not run a command in WSL. Check that WSL2 and the selected distribution are installed."
    exit 1
}
$kernelText = ($kernel | Select-Object -First 1).Trim()
Write-Host "WSL kernel: $kernelText"
if ($kernelText -match "Microsoft" -and $kernelText -notmatch "WSL2|microsoft-standard") {
    Write-Error "This looks like WSL1. Native Android 9 builds need WSL2. Convert the distribution with: wsl --set-version <name> 2"
    exit 1
}

$scriptPath = Join-Path $PSScriptRoot "build-base.sh"
if (-not (Test-Path -LiteralPath $scriptPath)) {
    Write-Error "Build script not found: $scriptPath"
    exit 1
}

function Convert-ToWslPath {
    param([string]$Path)
    $converted = & wsl.exe @distroArgs -- wslpath -a -u $Path 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $converted) {
        throw "Could not convert path to a WSL path: $Path"
    }
    return (($converted | Select-Object -First 1).Trim())
}

try {
    $wslScript = Convert-ToWslPath $scriptPath
    $buildArgs = @()
    if ($BuildRoot) {
        if ($BuildRoot.StartsWith("/")) {
            $wslBuildRoot = $BuildRoot
        } else {
            $wslBuildRoot = Convert-ToWslPath $BuildRoot
        }
        $buildArgs += @("--build-root", $wslBuildRoot)
    }
    if ($Jobs -gt 0) {
        $buildArgs += @("--jobs", "$Jobs")
    }
    if ($SkipSync) {
        $buildArgs += "--skip-sync"
    }
    if ($CheckOnly) {
        $buildArgs += "--check-only"
    }
    if ($AllowLowDisk) {
        $buildArgs += "--allow-low-disk"
    }
} catch {
    Write-Error $_.Exception.Message
    exit 1
}

Write-Host "Running build script in WSL2: $wslScript"
$wslArgs = @()
$wslArgs += $distroArgs
$wslArgs += @("--", "bash", $wslScript)
$wslArgs += $buildArgs
& wsl.exe @wslArgs
$code = $LASTEXITCODE
if ($null -eq $code) {
    $code = 1
}
if ($code -ne 0) {
    Write-Host "Build script failed with exit code $code." -ForegroundColor Red
}
exit $code
