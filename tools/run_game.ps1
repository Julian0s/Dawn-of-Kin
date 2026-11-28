# Launches Dawn of Kin in windowed mode using the resolved Godot 4.7.2 binary.

[CmdletBinding()]
param(
    [string]$Resolution = "1280x720",
    [int]$FixedFps = 0,
    [int]$QuitAfter = 0,
    [string]$LogFile = "",
    [switch]$DebugNavigation,
    [switch]$DebugCollisions,
    [switch]$FailOnWarnings,
    [Nullable[double]]$PostMoveWaitSec = $null,
    [switch]$EnableTestPauseKey,
    [string[]]$ExtraArgs = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "godot.ps1")

$root = Get-ProjectRoot
$argsList = @("--path", $root, "--resolution", $Resolution)

if ($FixedFps -gt 0) {
    $argsList += @("--fixed-fps", $FixedFps.ToString())
}
if ($QuitAfter -gt 0) {
    $argsList += @("--quit-after", $QuitAfter.ToString())
}
if ($LogFile -ne "") {
    $argsList += @("--log-file", $LogFile)
}
if ($DebugNavigation) {
    $argsList += "--debug-navigation"
}
if ($DebugCollisions) {
    $argsList += "--debug-collisions"
}

$userArgs = @()
if ($null -ne $PostMoveWaitSec) {
    if ([double]::IsNaN($PostMoveWaitSec) -or [double]::IsInfinity($PostMoveWaitSec) -or $PostMoveWaitSec -lt 0.0) {
        throw "PostMoveWaitSec must be a finite number >= 0 (e.g. 3, 8, or 15)."
    }
    $waitStr = $PostMoveWaitSec.ToString([System.Globalization.CultureInfo]::InvariantCulture)
    Write-Host "[Dawn of Kin] Experimental D-05 post-move wait: ${waitStr} s (MainScene default remains 8.0 s)" -ForegroundColor Cyan
    $userArgs += "--experimental-post-move-wait-sec=$waitStr"
}
if ($EnableTestPauseKey) {
    Write-Host "[Dawn of Kin] B4 test pause hotkey enabled: press P to pause/resume simulation (HB-06)" -ForegroundColor Cyan
    $userArgs += "--b4-test-pause-hotkey"
}

if ($ExtraArgs.Count -gt 0) {
    $argsList += $ExtraArgs
}
if ($userArgs.Count -gt 0) {
    if (-not ($argsList -contains "--")) {
        $argsList += "--"
    }
    $argsList += $userArgs
}

$res = Invoke-Godot -Arguments $argsList -FailOnWarnings:$FailOnWarnings
$res.AllLines | ForEach-Object { Write-Host $_ }

if (-not $res.Success) {
    exit $(if ($res.ExitCode -ne 0) { $res.ExitCode } else { 1 })
}
exit 0
