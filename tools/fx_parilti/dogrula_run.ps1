# Tüm efektlere parıltı önce/sonra (dogrula.gd) - GİZLİ masaüstü + YALITILMIŞ APPDATA. Kullanım: canli_run.ps1 (ortam FG_CHARS / FG_AB)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$tmp = Join-Path $env:TEMP "fx_parilti"
New-Item -ItemType Directory -Force $tmp | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
if (Test-Path $realUser) {
	Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
}
$log = Join-Path $PSScriptRoot 'out\dogrula_log.txt'
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/fx_parilti/dogrula.gd -- $($args -join ' ')"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 1500
} finally { $env:APPDATA = $saved }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'FPS|PARLATILAN|PARLAMAYAN|BOOTFAIL|SCRIPT ERROR' -Encoding utf8 | ForEach-Object { Write-Output "  $($_.Line)" }
