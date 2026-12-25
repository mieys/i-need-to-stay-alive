param([string[]]$Vars = @("oyun", "A", "B", "C", "0", "1", "2"), [int]$TimeoutSec = 150)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$fakeRoot = Join-Path $env:TEMP "felix_ip_appdata_$($Vars[0])"
New-Item -ItemType Directory -Force $fakeRoot | Out-Null
foreach ($v in $Vars) {
	$kare = Join-Path $env:TEMP "felix_ip_$v"
	New-Item -ItemType Directory -Force $kare | Out-Null
	Get-ChildItem $kare -Filter "k_*.png" -File | Remove-Item -Force
	$env:DKS_DIR = $kare.Replace('\', '/')
	$env:DKS_VAR = $v
	$log = Join-Path $kare "log_$v.txt"
	$saved = $env:APPDATA
	$env:APPDATA = $fakeRoot
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261224/felix_ip/cek.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Output "$v kod=$code"
	} finally { $env:APPDATA = $saved }
	Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|SHADER ERROR' -Encoding utf8 | Select-Object -Last 6 | ForEach-Object { "  $($_.Line)" }
}
Write-Output $kare
