# Yeni yaratik yetenekleri + kusatma (kf_capture.gd) - GIZLI masaustunde (hidden_launch.ps1), APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261210/kusatma_fx/kf_run.ps1
param([string]$Harita = "dort_kose", [string]$Only = "", [int]$TimeoutSec = 600)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "kusatma_cap"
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
$env:KF_DIR = $out
$env:KF_ONLY = $Only
$env:HARITA = $Harita
Get-ChildItem $out -Filter "*.png" -File -ErrorAction SilentlyContinue | Remove-Item -Force
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261210/kusatma_fx/kf_capture.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
	Remove-Item env:HARITA -ErrorAction SilentlyContinue
}
Get-Content $log | Select-String "SHOT|SIEGE|MARK|DIAG|RUN|LANE|BITTI|ERROR|SCRIPT|Parse|Invalid|error" | Select-Object -First 90
