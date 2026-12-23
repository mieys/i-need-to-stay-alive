$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$godot = "$env:USERPROFILE\.ziva\engines\godot\4.7.2\Godot.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
$log = Join-Path $PSScriptRoot 'out\log2.txt'
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/proto_20261223/antrenman/dogrula.gd" -WorkDir $proj -TimeoutSec 260
Write-Output "cikis $code $godot"
Select-String -Path $log -Pattern 'PROTO|SCRIPT ERROR|ERROR' | Select-Object -First 15 | ForEach-Object { $_.Line }
