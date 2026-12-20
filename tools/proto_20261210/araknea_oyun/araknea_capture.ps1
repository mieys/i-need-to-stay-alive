# Araknea gercek Main'de (madde 1147), GIZLI masaustunde (pencere cikmaz). APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261210/araknea_oyun/araknea_capture.ps1
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "araknea_cap"
New-Item -ItemType Directory -Force $cap | Out-Null
Remove-Item (Join-Path $cap "*.png") -ErrorAction SilentlyContinue
$env:AK_CAP_DIR = $cap
$saved = $env:APPDATA
$env:APPDATA = Join-Path $env:TEMP "araknea_cap_appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try {
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$cap\log.txt`" -s res://tools/proto_20261210/araknea_oyun/araknea_capture.gd" -WorkDir $proj -TimeoutSec 180
} finally { $env:APPDATA = $saved }
Write-Host "kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count) klasor=$cap"
