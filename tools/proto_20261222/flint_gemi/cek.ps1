param([string]$Script = "gemi_cek", [string[]]$Vars = @("A", "B", "C"), [int]$TimeoutSec = 200)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$kare = Join-Path $env:TEMP "flint_gemi_kare"
$fakeRoot = Join-Path $env:TEMP "flint_gemi_appdata_$($Vars[0])"
New-Item -ItemType Directory -Force $fakeRoot, $kare | Out-Null
foreach ($v in $Vars) {
	$env:GE_DIR = $kare
	$env:GE_VAR = $v
	$log = Join-Path $kare "log_$v.txt"
	$saved = $env:APPDATA
	$env:APPDATA = $fakeRoot
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 30 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261222/flint_gemi/$Script.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Output "$v kod=$code"
	} finally { $env:APPDATA = $saved }
	Get-Content $log | Select-String "SHOT|BITTI|SCRIPT ERROR|Parse Error" | Select-Object -First 8 | ForEach-Object { "$_" }
}
Write-Output $kare
