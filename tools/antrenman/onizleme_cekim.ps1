# KARAKTER SEÇİMİ ÖNİZLEMESİ görsel denetimi - GİZLİ masaüstünde (pencere görünmez, tools/fps_micro/hidden_launch.ps1).
# Kullanım: powershell -ExecutionPolicy Bypass -File tools/antrenman/onizleme_cekim.ps1   -> tools/antrenman/out/cekim_*.png
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
. "$proj\tools\fps_micro\hidden_launch.ps1"
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out') | Out-Null
$log = Join-Path $PSScriptRoot 'out\cekim_log.txt'
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/antrenman/onizleme_capture.gd" -WorkDir $proj -TimeoutSec 300
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|OLCUM|ONIZLEME|BOYUT|SCRIPT ERROR|ERROR' | ForEach-Object { Write-Output "  $($_.Line)" }
