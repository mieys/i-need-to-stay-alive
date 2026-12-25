# Evcil / ruhani onizleme senaryolarini GIZLI masaustunde ceker (ayri APPDATA). -Plan "pet:fok,spirit:can" -Tag once -Sure 12 -Ara 1
param([string]$Plan = "pet:kopek", [string]$Tag = "a", [string]$Sure = "12", [string]$Ara = "1", [int]$Zaman = 500)
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
. "$proj\tools\fps_micro\hidden_launch.ps1"
$env:SENARYO_PLAN = $Plan; $env:SENARYO_TAG = $Tag; $env:SENARYO_SURE = $Sure; $env:SENARYO_ARA = $Ara
$app = Join-Path $env:TEMP "senaryo_appdata_$Tag"
New-Item -ItemType Directory -Force $app | Out-Null
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out\senaryo') | Out-Null
$log = Join-Path $PSScriptRoot "out\senaryo\$Tag.log"
$real = $env:APPDATA
try {
	$env:APPDATA = $app
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --log-file `"$log`" -s tools/antrenman/senaryo_cekim.gd" -WorkDir $proj -TimeoutSec $Zaman
} finally { $env:APPDATA = $real }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SENARYO_SAYFA|acilmadi|SCRIPT ERROR|ERROR' | Select-Object -First 40 | ForEach-Object { Write-Output "  $($_.Line)" }
