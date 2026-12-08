# Düşük can hırpalanma prototipi (oyun_dogrula.gd) - GİZLİ masaüstü + YALITILMIŞ APPDATA (kullanıcı ayarı yok).
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "yarali_beden_dogrula"
$fakeRoot = Join-Path $tmp "appdata"
New-Item -ItemType Directory -Force $fakeRoot | Out-Null
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'out') | Out-Null
$log = Join-Path $PSScriptRoot 'out\log.txt'
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1600x600 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261202/yarali_beden/oyun_dogrula.gd"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 300
} finally { $env:APPDATA = $saved }
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'SHOT|SCRIPT ERROR|ERROR:|error' -Encoding utf8 | Select-Object -First 30 | ForEach-Object { Write-Output "  $($_.Line)" }
