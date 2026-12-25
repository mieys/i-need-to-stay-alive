param([int]$TimeoutSec = 170, [switch]$Film)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$out = Join-Path $PSScriptRoot "out"
$fakeRoot = Join-Path $env:TEMP "yumurta_oyun_appdata"
New-Item -ItemType Directory -Force $fakeRoot, $out | Out-Null
$env:YUMURTA_DIR = $out.Replace('\', '/')
$env:YUMURTA_FILM = if ($Film) { "1" } else { "0" }
$log = Join-Path $env:TEMP "yumurta_oyun_log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$avi = Join-Path $env:TEMP "yumurta_acilis.avi"
$extra = if ($Film) { "--write-movie `"$avi`" --fixed-fps 60" } else { "--audio-driver Dummy" }
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 $extra --log-file `"$log`" -s res://tools/proto_20261223/yumurta_acilis/cek_oyun.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "kod=$code"
} finally { $env:APPDATA = $saved }
Select-String -Path $log -Pattern 'SHOT|KONTROL|BITTI|BASLA|SCRIPT ERROR|Parse Error|ERROR|at:' -Encoding utf8 | Select-Object -First 60 | ForEach-Object { $_.Line }
