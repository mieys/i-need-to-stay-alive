# DENEME (madde 1314): gerçek main.tscn önizleme fizibilitesi - gizli masaüstünde. Çıktı: tools/antrenman/out/gercek_deneme*
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out') | Out-Null
$log = Join-Path $PSScriptRoot 'out\gercek_deneme_log.txt'
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/antrenman/gercek_deneme.gd" -WorkDir $proj -TimeoutSec 200
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'DENEME|SCRIPT ERROR|ERROR|WARNING' | ForEach-Object { Write-Output "  $($_.Line)" }
