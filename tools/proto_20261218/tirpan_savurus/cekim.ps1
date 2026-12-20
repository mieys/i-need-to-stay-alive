param([string]$X = "840", [string]$Y = "1030", [string[]]$Surum = @("eski", "yeni"))
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$env:TIRPAN_X = $X
$env:TIRPAN_Y = $Y
foreach ($v in $Surum) {
	$cap = Join-Path $env:TEMP "tirpan_savurus_$v"
	if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
	New-Item -ItemType Directory -Force "$cap\appdata" | Out-Null
	$env:APPDATA = "$cap\appdata"
	$env:TIRPAN_FX = $v
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --fixed-fps 60 --write-movie `"$cap\f.png`" --log-file `"$cap\log.txt`" -s res://tools/proto_20261218/tirpan_savurus/cekim.gd" -WorkDir $proj -TimeoutSec 240
	Write-Host "$v kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count) $cap"
}
