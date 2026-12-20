param([int]$TimeoutSec = 180)
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$out = Join-Path $PSScriptRoot 'out'
New-Item -ItemType Directory -Force $out | Out-Null
. "$proj\tools\fps_micro\hidden_launch.ps1"
$env:KC_OUT = $out
$log = Join-Path $out 'log.txt'
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --log-file `"$log`" -s tools/proto_20261212/kopya/kopya_capture.gd" -WorkDir $proj -TimeoutSec $TimeoutSec
Select-String -Path $log -Pattern 'SHOT|INFO|DONE|SCRIPT ERROR|ERROR: ' | Select-Object -First 40 | ForEach-Object { $_.Line }
Write-Output "cikis $code"
