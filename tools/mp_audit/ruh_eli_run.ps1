param([string]$Role, [string]$Label = "normal", [int]$Port = 7871, [string]$Talon = "0", [string]$Dir = "", [int]$TimeoutSec = 110)
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
if ($Dir -eq "") { $Dir = Join-Path $env:TEMP "ruh_eli_mp_$Label" }
New-Item -ItemType Directory -Force "$Dir\appdata_$Role" | Out-Null
$env:APPDATA = "$Dir\appdata_$Role"
$env:MP_ROLE = $Role; $env:MP_DIR = $Dir; $env:MP_PORT = "$Port"; $env:RE_TALON = $Talon
$env:LILSLAYERS_UNLOCK_ALL = "1"; $env:LILSLAYERS_UID = "uid$Role$Label"
$log = "$Dir\$Role.log"
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --audio-driver Dummy --log-file `"$log`" -s res://tools/mp_audit/ruh_eli_audit.gd" -WorkDir $proj -TimeoutSec $TimeoutSec
"[$Role $Label] kod=$code"
Get-Content $log -Encoding UTF8 | Select-String "^MP|SCRIPT ERROR|Parse Error|SHADER ERROR" | Select-Object -First 12 | ForEach-Object { "[$Role $Label] $($_.Line)" }
