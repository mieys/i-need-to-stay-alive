param([int]$TimeoutSec = 110, [string]$Harita = "", [string]$Betik = "cek")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$out = Join-Path $PSScriptRoot "out"
$fakeRoot = Join-Path $env:TEMP "sol_ust_appdata"
New-Item -ItemType Directory -Force $fakeRoot, $out | Out-Null
$env:HUDA_DIR = $out.Replace('\', '/')
$env:SOL_HARITA = $Harita
$log = Join-Path $env:TEMP "sol_ust_log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261222/sol_ust/$Betik.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "kod=$code"
} finally { $env:APPDATA = $saved }
Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|GEO|KULAK|LAYER|SILAH|METHOD|LEVELUP|sol_ust|scripts/hud|skill_icon' -Encoding utf8 | Select-Object -First 140 | ForEach-Object { $_.Line }
