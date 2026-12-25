param([int]$TimeoutSec = 280, [string]$Src, [string]$Key = "B", [string]$Betik = "cek.gd")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$out = Join-Path $Src "kare"
$fakeRoot = Join-Path $env:TEMP "melek_ucus_appdata_$Key"
New-Item -ItemType Directory -Force $fakeRoot, $out | Out-Null
$env:MU_OUT = $out.Replace('\', '/')
$env:MU_KEY = $Key
$env:MU_SRC = $Src.Replace('\', '/')
$log = Join-Path $out "log_$Key.txt"
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261224/melek_ucus/$Betik"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "kod=$code"
} finally { $env:APPDATA = $saved }
Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|at:' -Encoding utf8 | Select-Object -First 90 | ForEach-Object { $_.Line }
