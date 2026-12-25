param([string]$Wide = "0")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "cakram_testere_$Wide"
if (Test-Path $cap) { Remove-Item -Recurse -Force $cap }
New-Item -ItemType Directory -Force $cap | Out-Null
$env:BC_CAP_DIR = $cap
$env:BC_WIDE = $Wide
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --audio-driver Dummy --log-file `"$cap\log.txt`" -s res://tools/proto_20261224/cakram/cekim.gd" -WorkDir $proj -TimeoutSec 60
Write-Host "kod=$code kare=$((Get-ChildItem $cap -Filter *.png).Count)"
Select-String -Path "$cap\log.txt" -Pattern "SCRIPT ERROR|Parse Error|Invalid" | Select-Object -First 5
