$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "debug_menu_cek"
$fakeRoot = Join-Path $tmp "appdata"
New-Item -ItemType Directory -Force $fakeRoot | Out-Null
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out') | Out-Null
$log = Join-Path $tmp 'log.txt'
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261207/debug_menu/cek.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 240
} finally { $env:APPDATA = $saved }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|CLICK|!!|w=|SCRIPT ERROR|ERROR: (?!Signal)' -Encoding utf8 | Select-Object -First 60 | ForEach-Object { Write-Output "  $($_.Line)" }
