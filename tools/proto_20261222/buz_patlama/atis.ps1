param([int]$TimeoutSec = 150, [string]$Final = "0")
$env:BP_FINAL = $Final
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$kare = Join-Path $env:TEMP "buz_patlama_atis$Final"
$fake = Join-Path $env:TEMP "buz_patlama_appdata$Final"
New-Item -ItemType Directory -Force $fake, $kare | Out-Null
Get-ChildItem $kare -Filter "*.png" -File | Remove-Item -Force
$env:BP_DIR = $kare.Replace('\', '/')
$env:BP_ART = (Join-Path $PSScriptRoot "out").Replace('\', '/')
$log = Join-Path $kare "log.txt"
$saved = $env:APPDATA
$env:APPDATA = $fake
try {
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --fixed-fps 60 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261222/buz_patlama/atis.gd" -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "kod=$code"
} finally { $env:APPDATA = $saved }
Select-String -Path $log -Pattern 'SHOT|BITTI|SCRIPT ERROR|Parse Error|cek.gd|kirik_buz|fx_enchant' -Encoding utf8 | Select-Object -First 20 | ForEach-Object { "  $($_.Line)" }
Write-Output $kare
