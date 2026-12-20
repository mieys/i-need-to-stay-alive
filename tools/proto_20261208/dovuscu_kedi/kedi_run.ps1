# Dovuscu Kedi gercek oyunda (kedi_smoke.gd, kare yakalama acik) - GIZLI masaustunde (hidden_launch.ps1), APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261208/dovuscu_kedi/kedi_run.ps1
param([int]$TimeoutSec = 240, [string]$Mode = "")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "kedi_cap"
New-Item -ItemType Directory -Force $tmp | Out-Null
# DIKKAT: cikti klasoru YALNIZ bu prototipin out\oyun'u - temizlik satiri burayi siler.
$out = Join-Path $PSScriptRoot "out\oyun"
New-Item -ItemType Directory -Force $out | Out-Null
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
if ($Mode -eq "") { Get-ChildItem $out -Filter "*.png" -File -ErrorAction SilentlyContinue | Remove-Item -Force }
$env:KEDI_SHOTS = $out
$env:KEDI_MODE = $Mode
$env:KEDI_LOG = Join-Path $tmp "kedi.txt"
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261208/dovuscu_kedi/kedi_smoke.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
	Remove-Item env:KEDI_SHOTS, env:KEDI_LOG, env:KEDI_MODE -ErrorAction SilentlyContinue
}
Get-Content $log | Select-String "KEDI|SCRIPT ERROR|Parse Error" | Select-Object -Last $(if ($Mode -ne "") { 40 } else { 6 })
(Get-ChildItem $out -Filter "*.png").Count
