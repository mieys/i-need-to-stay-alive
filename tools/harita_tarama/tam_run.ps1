# Ana harita tam tarama yakalaması (tam_capture.gd) - GİZLİ masaüstünde. Kullanım:
#   powershell -ExecutionPolicy Bypass -File tools/harita_tarama/tam_run.ps1 [-Yalin]
param([switch]$Yalin)
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out') | Out-Null
$log = Join-Path $PSScriptRoot 'out\tam_log.txt'
$extra = ''
if ($Yalin) { $extra = " -- yalin" }
if ($args.Count -gt 0) { if ($extra -eq "") { $extra = " --" }; $extra += " " + ($args -join " ") }
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/harita_tarama/tam_capture.gd$extra" -WorkDir $proj -TimeoutSec 600
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|SCRIPT ERROR' | ForEach-Object { Write-Output "  $($_.Line)" }
