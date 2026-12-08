# SİSLİ BATAKLIK su dokuları (tools/gen_su_dokusu.gd -- bataklik_ada) GİZLİ masaüstünde (pencere görünmez; betik pencere ister).
# Kullanım: powershell -ExecutionPolicy Bypass -File tools/bataklik_ada/su_dokusu.ps1   (sonra --headless --import)
$ErrorActionPreference = 'Continue'
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$out = Join-Path $PSScriptRoot "out"
New-Item -ItemType Directory -Force $out | Out-Null
$log = Join-Path $out "su_dokusu_log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$argLine = "--path `"$proj`" --windowed --resolution 320x180 --audio-driver Dummy --log-file `"$log`" -s tools/gen_su_dokusu.gd -- bataklik_ada"
$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 300
Write-Output "cikis $code"
if (Test-Path $log) { Get-Content $log | Where-Object { $_ -notmatch "invalid UID|leaked|still in use|^\s*at:" } | Select-Object -Last 25 }
