# Savas Kusu lazeri + Metanet Kusu paritisi gercek Main'de, GIZLI masaustunde (pencere cikmaz). APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261212/kuslar/kus_capture.ps1
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "kus_cap"
New-Item -ItemType Directory -Force $cap | Out-Null
Remove-Item (Join-Path $cap "*.png") -ErrorAction SilentlyContinue
$env:KUS_CAP_DIR = $cap
$saved = $env:APPDATA
$env:APPDATA = Join-Path $env:TEMP "kus_cap_appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try {
	foreach ($pet in @($(if ($env:KUS_ONLY) { $env:KUS_ONLY } else { "kelebek" }), "peri") | Select-Object -Unique) {
		$env:KUS_PET = $pet
		$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$cap\log_$pet.txt`" -s res://tools/proto_20261212/kuslar/kus_capture.gd" -WorkDir $proj -TimeoutSec 180
		Write-Host "$pet kod=$code"
	}
} finally { $env:APPDATA = $saved }
Write-Host "kare=$((Get-ChildItem $cap -Filter *.png).Count) klasor=$cap"
