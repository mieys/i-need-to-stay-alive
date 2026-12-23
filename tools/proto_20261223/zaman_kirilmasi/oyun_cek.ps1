param([string]$Vars = "A,B,C", [int]$TimeoutSec = 240)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$kare = Join-Path $env:TEMP "zaman_kirilmasi_kare"
$fakeRoot = Join-Path $env:TEMP "zaman_kirilmasi_appdata"
New-Item -ItemType Directory -Force $fakeRoot, $kare | Out-Null
foreach ($v in $Vars.Split(",")) {
	Get-ChildItem $kare -Filter "$($v)_*.jpg" -File | Remove-Item -Force
	$env:ZK_DIR = $kare.Replace('\', '/')
	$env:ZK_VAR = $v
	$log = Join-Path $kare "log_$v.txt"
	$saved = $env:APPDATA
	$env:APPDATA = "$fakeRoot`_$v"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261223/zaman_kirilmasi/oyun_cek.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Output "$v kod=$code"
	} finally { $env:APPDATA = $saved }
	Select-String -Path $log -Pattern 'SHOT|SCRIPT ERROR|Parse Error|SHADER ERROR|zaman' -Encoding utf8 | Select-Object -First 20 | ForEach-Object { "  $($_.Line)" }
}
Write-Output $kare
