param([string]$Script = 'cek_poz.gd', [string]$Res = '960x640')
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$fakeRoot = Join-Path $env:TEMP "lyra_cek\appdata"
New-Item -ItemType Directory -Force $fakeRoot | Out-Null
$log = Join-Path $PSScriptRoot 'out\log.txt'
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution $Res --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261207/lyra_krater/$Script"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 400
} finally { $env:APPDATA = $saved }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|SCRIPT ERROR|ERROR:|error' -Encoding utf8 | Select-Object -First 45 | ForEach-Object { Write-Output "  $($_.Line)" }
