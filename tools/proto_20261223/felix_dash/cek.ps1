param([string]$Kinds = "0,A,B,C,D", [string]$Hour = "150", [int]$TimeoutSec = 400)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$kare = Join-Path $env:TEMP "felix_dash_kare"
$fakeRoot = Join-Path $env:TEMP ("felix_dash_appdata_" + $Kinds.Replace(",", "") + $Hour)
New-Item -ItemType Directory -Force $fakeRoot, $kare | Out-Null
foreach ($v in @("h$Hour")) {
	$kare = Join-Path $kare $v
	New-Item -ItemType Directory -Force $kare | Out-Null
	Get-ChildItem $kare -Filter "none" -File | Remove-Item -Force
	$env:DKS_DIR = $kare.Replace('\', '/')
	$env:DKS_KINDS = $Kinds
	$env:DKS_TIME = $Hour
	$log = Join-Path $kare ("log_" + $Kinds.Replace(",", "") + ".txt")
	$saved = $env:APPDATA
	$env:APPDATA = $fakeRoot
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261223/felix_dash/cek.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Output "$v kod=$code"
	} finally { $env:APPDATA = $saved }
	Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|SHADER ERROR' -Encoding utf8 | Select-Object -First 60 | ForEach-Object { "  $($_.Line)" }
}
Write-Output $kare
