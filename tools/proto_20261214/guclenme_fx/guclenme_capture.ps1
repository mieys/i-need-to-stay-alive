# Guclendirme secme efekti prototipleri, gercek Main'de, GIZLI masaustunde. APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261214/guclenme_fx/guclenme_capture.ps1 [-Map col_ada] [-Char 1] [-Tiers]
param([string]$Map = "dort_kose", [int]$Char = 1, [string]$Out = "", [switch]$Tiers, [switch]$Game)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
if ($Out -eq "") { $Out = Join-Path $env:TEMP "guclenme_cap" }
New-Item -ItemType Directory -Force $Out | Out-Null
$env:GUC_CAP_DIR = $Out
$env:GUC_MAP = $Map
$env:GUC_CHAR = "$Char"
$env:GUC_TIERS = if ($Tiers) { "1" } else { "0" }
$env:GUC_GAME = if ($Game) { "1" } else { "0" }
$saved = $env:APPDATA
$env:APPDATA = Join-Path $env:TEMP "guclenme_cap_appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try {
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$Out\log.txt`" -s res://tools/proto_20261214/guclenme_fx/guclenme_capture.gd" -WorkDir $proj -TimeoutSec 280
	Write-Host "kod=$code"
} finally { $env:APPDATA = $saved }
Get-Content "$Out\log.txt" | Select-String "SHOT|SCRIPT ERROR|Parse Error|guclenme" | Select-Object -First 20
Write-Host "kare=$((Get-ChildItem $Out -Filter *.png).Count) klasor=$Out"
