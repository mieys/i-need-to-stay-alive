param([string]$Harita, [string]$X, [string]$Y, [string]$Glow = "1")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$env:TIRPAN_HARITA = $Harita; $env:TIRPAN_X = $X; $env:TIRPAN_Y = $Y; $env:TIRPAN_GLOW = $Glow
$cap = Join-Path $env:TEMP "tirpan_oyunda_${Harita}_$Glow"
if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
New-Item -ItemType Directory -Force "$cap\appdata" | Out-Null
$env:APPDATA = "$cap\appdata"
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --fixed-fps 60 --write-movie `"$cap\f.png`" --log-file `"$cap\log.txt`" -s res://tools/proto_20261218/tirpan_savurus/oyunda.gd" -WorkDir $proj -TimeoutSec 60
Write-Host "$Harita glow=$Glow kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count)"
