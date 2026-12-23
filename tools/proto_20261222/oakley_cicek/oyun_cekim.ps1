param([string]$Betik = "oyun_cekim")
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$cap = Join-Path $env:TEMP "oakley_cicek_oyun"
New-Item -ItemType Directory -Force "$cap\appdata" | Out-Null
$env:APPDATA = "$cap\appdata"
$env:SAR_OUT = $cap
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$cap\log.txt`" -s res://tools/proto_20261222/oakley_cicek/$Betik.gd" -WorkDir $proj -TimeoutSec 100
Write-Host "kod=$code $cap"
Select-String -Path "$cap\log.txt" -Pattern "BITTI|OLCUM|ERROR|error" | Select-Object -First 15 | % { $_.Line }
