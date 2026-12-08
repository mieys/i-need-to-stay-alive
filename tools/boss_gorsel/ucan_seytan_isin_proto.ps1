# Ucan Seytan kozmik isin prototipleri (elden cikis + tam tur, gunduz + gece): GIZLI masaustu, APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/boss_gorsel/ucan_seytan_isin_proto.ps1 [-Map col_ada]
param([string]$Map = "col_ada", [int]$TimeoutSec = 240)
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$cap = Join-Path $env:TEMP "ucan_isin_proto"
if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
New-Item -ItemType Directory -Force $cap | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $cap "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
if (Test-Path $realUser) {
	Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
	foreach ($d in "vulkan", "shader_cache") {
		if (Test-Path (Join-Path $realUser $d)) {
			robocopy (Join-Path $realUser $d) (Join-Path $fakeUser $d) /E /NFL /NDL /NJH /NJS /NP | Out-Null
		}
	}
}
$env:BC_CAP_DIR = $cap
$env:BC_MAP = $Map
$log = Join-Path $cap "log.txt"
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --audio-driver Dummy --log-file `"$log`" -s res://tools/boss_gorsel/ucan_seytan_isin_proto.gd" -WorkDir $proj -TimeoutSec $TimeoutSec
} finally {
	$env:APPDATA = $savedAppData
}
Write-Host "kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count) klasor=$cap"
