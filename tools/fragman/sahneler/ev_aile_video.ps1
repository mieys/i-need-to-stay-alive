param([int]$Sec = 45, [int]$Fps = 30, [int]$TimeoutSec = 900, [int]$Logo = 1, [string]$Ad = "ev_aile_yeni_ev", [string]$OutDir = "",
	[int]$W = 1920, [int]$H = 1080, [string]$Kareler = "", [int]$Tohum = 0)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "$env:USERPROFILE\.ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "ev_aile_video\$Ad"
New-Item -ItemType Directory -Force $tmp | Out-Null
$out = if ($OutDir) { $OutDir } else { Join-Path $PSScriptRoot "out" }
New-Item -ItemType Directory -Force $out | Out-Null
$avi = Join-Path $tmp "$Ad.avi"
if (Test-Path $avi) { Remove-Item $avi -Force }
$fakeRoot = Join-Path $tmp "appdata"
New-Item -ItemType Directory -Force $fakeRoot | Out-Null
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$frames = $Sec * $Fps
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
$env:FRAGMAN_LOGO = "$Logo"
$env:FRAGMAN_LOG = "1"
if ($Tohum -gt 0) { $env:FRAGMAN_SEED = "$Tohum" }
try {
	$argLine = "--path `"$proj`" --windowed --resolution ${W}x${H} --write-movie `"$avi`" --fixed-fps $Fps --quit-after $frames --log-file `"$log`" res://tools/fragman/sahneler/ev_aile.tscn"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
	$env:FRAGMAN_LOGO = $null
	$env:FRAGMAN_LOG = $null
	$env:FRAGMAN_SEED = $null
}
Get-Content $log | Select-String "ERROR|WARNING|FRAGMAN" | Select-Object -First 70
if (-not (Test-Path $avi)) { Write-Host "AVI YOK"; exit 1 }
$mp4 = Join-Path $out "$Ad.mp4"
if ($Kareler) { python -I "$PSScriptRoot\ev_aile_video.py" "$avi" "$mp4" --kare $Kareler $out } else { python -I "$PSScriptRoot\ev_aile_video.py" "$avi" "$mp4" }
Remove-Item $avi -Force
