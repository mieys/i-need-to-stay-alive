$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "dusuk_can_solma"
New-Item -ItemType Directory -Force $tmp | Out-Null
$avi = Join-Path $tmp "yakalama.avi"
if (Test-Path $avi) { Remove-Item $avi -Force }
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
if (Test-Path $realUser) {
	Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
}
$log = Join-Path $tmp "log.txt"
$saved = $env:APPDATA
$env:SHOT_DIR = $tmp.Replace('\', '/')
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1280x720 --log-file `"$log`" -s res://tools/proto_20261216/dusuk_can_solma/yakala.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 900
} finally { $env:APPDATA = $saved }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|VURUS|SCRIPT ERROR|Parse Error' -Encoding utf8 | ForEach-Object { Write-Output "  $($_.Line)" }
Write-Output "kareler $tmp"
