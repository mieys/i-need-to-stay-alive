param([string]$Online = "0")
. "$PSScriptRoot\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$tmp = Join-Path $env:TEMP "oda_probe"
New-Item -ItemType Directory -Force $tmp | Out-Null
$out = Join-Path $tmp "probe.txt"; $log = Join-Path $tmp "godot.log"
Remove-Item $out, $log -Force -ErrorAction SilentlyContinue
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$real = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fake = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fake | Out-Null
Get-ChildItem $real -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fake $_.Name) -Force }
$env:ODA_OUT = $out; $env:ODA_FIRST = "res://scenes/main_menu.tscn"; $env:ODA_ONLINE = $Online; $env:ODA_PRELOAD = "1"
$saved = $env:APPDATA; $env:APPDATA = $fakeRoot
try {
  $argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" res://tools/fps_micro/oda_probe.tscn"
  $code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec 60
} finally { $env:APPDATA = $saved }
"cikis kodu: $code"
Get-Content $out -ErrorAction SilentlyContinue
