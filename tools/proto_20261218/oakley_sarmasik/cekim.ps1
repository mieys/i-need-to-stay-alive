. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "oakley_sarmasik"
if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
New-Item -ItemType Directory -Force "$cap\appdata" | Out-Null
$env:APPDATA = "$cap\appdata"
$env:SAR_OUT = $cap
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$cap\log.txt`" -s res://tools/proto_20261218/oakley_sarmasik/cekim.gd" -WorkDir $proj -TimeoutSec 240
Write-Host "kod=$code $cap"
Get-ChildItem $cap -Filter *.png | % { $_.Name }
Select-String -Path "$cap\log.txt" -Pattern "SPAWN|r=|BITTI|ERROR" | Select-Object -First 15 | % { $_.Line }
