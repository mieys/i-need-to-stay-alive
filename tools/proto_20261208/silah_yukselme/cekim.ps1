. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "silah_yukselme_cap"
if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
New-Item -ItemType Directory -Force "$cap\appdata" | Out-Null
$env:BC_CAP_DIR = $cap
$env:APPDATA = "$cap\appdata"
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$cap\log.txt`" -s res://tools/proto_20261208/silah_yukselme/cekim.gd" -WorkDir $proj -TimeoutSec 120
Write-Host "kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count) klasor=$cap"
