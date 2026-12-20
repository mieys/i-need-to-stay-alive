# Oyun sonu -> ana menu donusu, host + 1 istemci (buyuk_test.gd menu_donus BT_HOW=host_kayit / mp_client). Cikti: out/<Label>/{host,client}.log
param([string]$Label = "mpson", [string]$How = "host_kayit", [int]$TimeoutSec = 240)
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$outRoot = Join-Path $PSScriptRoot "out\$Label"
New-Item -ItemType Directory -Force $outRoot | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$tmp = Join-Path $env:TEMP "buyuk_test"
function New-Fake($role) {
	$root = Join-Path $tmp "mpson_$role"
	New-Item -ItemType Directory -Force (Join-Path $root "Godot\app_userdata\$appName") | Out-Null
	return $root
}
$saved = $env:APPDATA
$procs = @()
try {
	$env:BT_OUT = Join-Path $outRoot "shots"
	$env:BT_PLAYERS = "2"
	$env:LILSLAYERS_UID = "uidmpsonclient"
	$env:BT_MODE = "mp_client"
	$env:APPDATA = New-Fake "client"
	$clog = Join-Path $outRoot "client.log"
	$procs += Start-Process -FilePath $godot -ArgumentList @("--headless", "--path", "`"$proj`"", "--log-file", "`"$clog`"", "-s", "res://tools/buyuk_test/buyuk_test.gd") -NoNewWindow -PassThru
	$env:LILSLAYERS_UID = "uidmpsonhost"
	$env:BT_MODE = "menu_donus"
	$env:BT_HOW = $How
	$env:APPDATA = New-Fake "host"
	$hlog = Join-Path $outRoot "host.log"
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$hlog`" -s res://tools/buyuk_test/buyuk_test.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "host kod=$code"
} finally {
	$env:APPDATA = $saved
	foreach ($p in $procs) { if (-not $p.HasExited) { if (-not $p.WaitForExit(5000)) { $p.Kill() } } }
}
