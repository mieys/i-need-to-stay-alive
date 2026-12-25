# Pariah tanitim sahneleri: gizli masaustunde (pencere cikmaz), bos kullanici klasoruyle calisir.
#   powershell -ExecutionPolicy Bypass -File tools/fragman/pariahlar/cek.ps1 -Betik kesif.gd -Vars "PS_MAPS=dort_kose,col_ada"
#   powershell -ExecutionPolicy Bypass -File tools/fragman/pariahlar/cek.ps1 -Vars "PS_ONLY=1,7"
param([string]$Betik = "pariah_sahne.gd", [string]$Out = "", [string]$Vars = "", [int]$TimeoutSec = 900)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
if ($Out -eq "") { $Out = Join-Path $env:TEMP "pariah_sahne" }
$fakeRoot = Join-Path $env:TEMP ("pariah_sahne_appdata_" + (Split-Path $Out -Leaf))
New-Item -ItemType Directory -Force $fakeRoot, $Out | Out-Null
$env:PS_DIR = $Out.Replace('\', '/')
foreach ($kv in ($Vars -split ';')) { if ($kv -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] } }
$log = Join-Path $Out "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/fragman/pariahlar/$Betik"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "kod=$code"
} finally { $env:APPDATA = $saved }
Select-String -Path $log -Pattern 'SHOT|KLIP|EV_ONU|SAHNE|UYARI|BITTI|SCRIPT ERROR|Parse Error|SHADER ERROR|   at: ' -Encoding utf8 | Select-Object -First 160 | ForEach-Object { $_.Line }
