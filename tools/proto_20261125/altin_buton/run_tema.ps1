# ALTIN BUTON 2. tur (tema) yakalaması - GİZLİ masaüstünde (pencere görünmez). Önce: python gen_altin_buton.py; sonra: python ozet.py
# Kullanım: run_tema.ps1 -Mode sizes ; python gen_tema_buton.py ; run_tema.ps1 ; python ozet_tema.py
param([string]$Mode = "shots")
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
$out = Join-Path $PSScriptRoot 'out'
New-Item -ItemType Directory -Force $out | Out-Null
$env:CAP_OUT = $out
$env:CAP_TEX = Join-Path $out "tema"
$env:CAP_MODE = $Mode
## Kullanıcının kayıtları/ayarları etkilenmesin
$env:APPDATA = Join-Path $out 'appdata'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$log = Join-Path $out "log_tema.txt"
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/proto_20261125/altin_buton/tema_capture.gd" -WorkDir $proj -TimeoutSec 600
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|SIZES|EKSIK|SCRIPT ERROR|Parse Error|ERROR' | ForEach-Object { Write-Output "  $($_.Line)" }
