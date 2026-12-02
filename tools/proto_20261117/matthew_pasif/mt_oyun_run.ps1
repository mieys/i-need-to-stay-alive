# Matthew hayalet izi + Q atil-vur-don (madde 781) gercek cizici yakalamasi (mt_oyun_capture.gd) - GIZLI masaustunde (hidden_launch.ps1), APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261117/matthew_pasif/mt_oyun_run.ps1
# Cikti: out/oyun_kareler/p_###.png
param([int]$TimeoutSec = 120, [string]$Script = "mt_oyun_capture.gd", [string]$OutName = "oyun_kareler")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "mt_oyun_cap"
New-Item -ItemType Directory -Force $tmp | Out-Null
$out = Join-Path $PSScriptRoot "out\$OutName"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force $out | Out-Null
$env:MT_CAP_DIR = $out
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$savedAppData = $env:APPDATA
$env:APPDATA = Join-Path $tmp "appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261117/matthew_pasif/$Script"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
}
Get-Content $log | Select-String "SHOT|BITTI|ERROR|SCRIPT" | Select-Object -First 40
