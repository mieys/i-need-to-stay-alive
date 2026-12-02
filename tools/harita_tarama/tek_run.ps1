$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
$log = Join-Path $PSScriptRoot 'out\tek_log.txt'
$q = ($args | ForEach-Object { "`"$_`"" }) -join ' '
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 640x400 --log-file `"$log`" -s tools/harita_tarama/tek_katman.gd -- $q" -WorkDir $proj -TimeoutSec 300
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SCRIPT ERROR' | ForEach-Object { Write-Output "  $($_.Line)" }
