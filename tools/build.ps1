param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$Exe = "$Root\build\windows\tile-height-tactics.exe"
$Pck = "$Root\web\index.pck"

function Invoke-Godot([string]$Step, [string]$Arguments) {
    Write-Host "== $Step"
    $Process = Start-Process $Godot "--headless $Arguments" -Wait -PassThru -NoNewWindow
    if ($Process.ExitCode -ne 0) { throw "$Step failed ($($Process.ExitCode))" }
}

Invoke-Godot "import" "--path `"$Root`" --import"
Invoke-Godot "check assets" "--path `"$Root`" -s res://tests/check_assets.gd -- --release"

New-Item -ItemType Directory -Force "$Root\build\windows" | Out-Null
Remove-Item $Exe, $Pck -ErrorAction SilentlyContinue
Invoke-Godot "export windows" "--path `"$Root`" --export-release `"Windows Desktop`" `"$Exe`""
Invoke-Godot "export web" "--path `"$Root`" --export-release Web `"$Root\web\index.html`""

foreach ($Build in $Exe, $Pck) {
    if (-not (Test-Path $Build)) { throw "missing build: $Build" }
    Invoke-Godot "probe $Build" "--path `"$Root\tools\pack_probe`" -s res://probe.gd -- `"$Build`""
}
Write-Host "BUILD OK"
