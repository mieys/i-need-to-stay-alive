# Boss efekt prototipleri yakalamasi (boss_fx_capture.gd) - GIZLI masaustunde (hidden_launch.ps1), APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261123/boss_fx/boss_fx_run.ps1 -Set gonca [-Only ring,drain]
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261123/boss_fx/boss_fx_run.ps1 -Set medusa
param([ValidateSet("gonca", "medusa")][string]$Set = "gonca", [string]$Only = "", [int]$TimeoutSec = 520)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "boss_fx_cap"
New-Item -ItemType Directory -Force $tmp | Out-Null
# DIKKAT (madde 516 kazasi): cikti klasoru YALNIZ bu prototipin out\<Set>'i - temizlik satiri burayi siler.
$out = Join-Path $PSScriptRoot "out\$Set"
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
$env:BF_DIR = $out
$env:BF_SET = $Set
$env:BF_ONLY = $Only
$env:HARITA = if ($Set -eq "gonca") { "bataklik" } else { "col" }
if ($Only -eq "") { Get-ChildItem $out -Filter "*.png" -File -ErrorAction SilentlyContinue | Remove-Item -Force }
$log = Join-Path $tmp "log_$Set.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261123/boss_fx/boss_fx_capture.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
	Remove-Item env:HARITA -ErrorAction SilentlyContinue
}
Get-Content $log | Select-String "SHOT|BITTI|GOC|ERROR|SCRIPT|Parse|Invalid|error" | Select-Object -First 60
