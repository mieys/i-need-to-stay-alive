# Gizli masaustunde, ayri APPDATA ile. -Plan "char:3,weapon:yay" -Tag once
param([string]$Plan = "char:3", [string]$Tag = "a")
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
. "$proj\tools\fps_micro\hidden_launch.ps1"
$env:RUH_PLAN = $Plan; $env:RUH_TAG = $Tag
$app = Join-Path $env:TEMP "ruh_cekim_appdata_$Tag"
New-Item -ItemType Directory -Force $app | Out-Null
$log = Join-Path $PSScriptRoot "out\$Tag.log"
$real = $env:APPDATA
try {
	$env:APPDATA = $app
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1920x1080 --log-file `"$log`" -s tools/proto_20261223/ruh_onizleme/cekim.gd" -WorkDir $proj -TimeoutSec 110
} finally { $env:APPDATA = $real }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'RUH|ERROR|WARNING' | ForEach-Object { Write-Output "  $($_.Line)" }
