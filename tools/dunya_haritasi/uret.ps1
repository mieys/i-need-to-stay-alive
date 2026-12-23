# DUNYA HARITASI (madde 606): secilebilir haritalari GIZLI masaustunde gercek ciziciyle cizer (hidden_launch.ps1, APPDATA yalitilir).
# Harita eklenince / degisince:
#   powershell -ExecutionPolicy Bypass -File tools/dunya_haritasi/uret.ps1      (haritalari ciz -> tools/dunya_haritasi/out/render4_*.png)
#   python -I tools/dunya_haritasi/uret.py                                      (kita + bolge indeksi + scripts/world_map_meta.gd)
#   Godot --headless --import                                                   (yeni dokular)
# Yeni harita uret.py REGIONS listesine elle yerlestirilir (konum / cerceveden kalan hucre).
param([string]$Script = "render.gd", [string]$Only = "", [int]$TimeoutSec = 400)
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$out = Join-Path $PSScriptRoot "out"
New-Item -ItemType Directory -Force $out | Out-Null
$tmp = Join-Path $env:TEMP "dunya_haritasi_uret"
New-Item -ItemType Directory -Force $tmp | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
if (Test-Path $realUser) {
	Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
	foreach ($d in "vulkan", "shader_cache") {
		if ((Test-Path (Join-Path $realUser $d)) -and -not (Test-Path (Join-Path $fakeUser $d))) {
			robocopy (Join-Path $realUser $d) (Join-Path $fakeUser $d) /E /NFL /NDL /NJH /NJS /NP | Out-Null
		}
	}
}
$env:DUNYA_OUT = $out
$env:DUNYA_ONLY = $Only
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/dunya_haritasi/$Script"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
}
Get-Content $log | Select-String "SHOT|VERI|!!|ERROR|SCRIPT|Parse" | Select-Object -First 60
