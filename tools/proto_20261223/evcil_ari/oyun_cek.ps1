# Evcil efekt taslaklari oyun ici cekim (gizli masaustu, APPDATA yalitilir)
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261223/evcil_fok/cek.ps1
param([string]$Kinds = "A,B,C", [string]$Dirs = "sag", [string]$Kar = "5", [int]$TimeoutSec = 280)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$out = Join-Path $PSScriptRoot "out"
New-Item -ItemType Directory -Force $out | Out-Null
$tmp = Join-Path $env:TEMP ("ari_cap_" + ($Kinds + "_" + $Dirs + "_" + $Kar).Replace(",", ""))
New-Item -ItemType Directory -Force $tmp | Out-Null
$kare = Join-Path $tmp "kare"; New-Item -ItemType Directory -Force $kare | Out-Null; Remove-Item "$kare\*.png" -ErrorAction SilentlyContinue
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
$env:EV_DIR = $kare
$env:EV_KAR = $Kar; $env:EV_KINDS = $Kinds; $env:EV_DIRS = $Dirs
$log = Join-Path $tmp "log.txt"
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	if (Test-Path $log) { Remove-Item $log -Force }
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261223/evcil_ari/oyun_cek.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
	Get-Content $log | Select-String "SHOT|EVCIL|SCRIPT ERROR|evcil_ari|Parse Error|SHADER ERROR" | Select-Object -First 30
} finally {
	$env:APPDATA = $savedAppData
}
