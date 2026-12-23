# Eski arayuz taramasi: gizli masaustunde once / sonra goruntusu. APPDATA yalitilir.
#   powershell -ExecutionPolicy Bypass -File tools/proto_20261223/eski_arayuz/cek.ps1 -Tag once [-Only "yeniden,bitti"]
param([string]$Tag = "sonra", [string]$Only = "", [int]$TimeoutSec = 115)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$out = Join-Path $PSScriptRoot "out\$Tag"
New-Item -ItemType Directory -Force $out | Out-Null
$tmp = Join-Path $env:TEMP "eski_arayuz_cap_$Tag"
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
foreach ($d in "vulkan", "shader_cache") {
	if ((Test-Path (Join-Path $realUser $d)) -and -not (Test-Path (Join-Path $fakeUser $d))) {
		robocopy (Join-Path $realUser $d) (Join-Path $fakeUser $d) /E /NFL /NDL /NJH /NJS /NP | Out-Null
	}
}
$env:EA_DIR = $out; $env:EA_ONLY = $Only
$log = Join-Path $tmp "log.txt"
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261223/eski_arayuz/cek.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally { $env:APPDATA = $saved }
Get-Content $log | Select-String "SHOT|SCRIPT ERROR|Parse Error|at: " | Select-Object -First 40
