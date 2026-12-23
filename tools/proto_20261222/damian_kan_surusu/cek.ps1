param([string[]]$Vars = @("yeni", "eski"), [int]$TimeoutSec = 420)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$kare = Join-Path $env:TEMP "damian_kan_surusu_kare"
$fakeRoot = Join-Path $env:TEMP "damian_kan_surusu_appdata_$($Vars[0])"
New-Item -ItemType Directory -Force $fakeRoot, $kare | Out-Null
foreach ($v in $Vars) {
	Get-ChildItem $kare -Filter "${v}_*.jpg" -File | Remove-Item -Force
	$env:DKS_DIR = $kare.Replace('\', '/')
	$env:DKS_VAR = $v
	$log = Join-Path $kare "log_$v.txt"
	$saved = $env:APPDATA
	$env:APPDATA = $fakeRoot
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261222/damian_kan_surusu/cek.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Output "$v kod=$code"
	} finally { $env:APPDATA = $saved }
	Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|SHADER ERROR|kan_surusu|cek.gd' -Encoding utf8 | Select-Object -First 25 | ForEach-Object { "  $($_.Line)" }
}
Write-Output $kare
