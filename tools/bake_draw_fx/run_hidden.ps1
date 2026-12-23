# Herhangi bir -s betigini kullanicinin GORMEDIGI gizli masaustunde kosar (spritesheet donusumu 2026-12-21).
#   powershell -File tools/bake_draw_fx/run_hidden.ps1 -Script res://tools/fx_perf_sweep.gd -Env "FXS_N=10" -Out C:\x\sonuc.txt [-Res 960x540] [-Timeout 600]
# Kullanici verisi yalitilir (APPDATA gecici klasore). Cikti: log dosyasi (print satirlari). Kilit: docs/.test_kilidi (cagiran koyar/siler).
param([string]$Script, [string]$Env = "", [string]$Out, [string]$Res = "960x540", [int]$Timeout = 600, [string]$Extra = "")
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$tmp = Join-Path $env:TEMP "bake_draw_fx"
New-Item -ItemType Directory -Force $tmp | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
if (Test-Path $realUser) {
	Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $fakeUser $_.Name) -Force }
	foreach ($d in "vulkan", "shader_cache") {
		if ((Test-Path (Join-Path $realUser $d)) -and -not (Test-Path (Join-Path $fakeUser $d))) {
			robocopy (Join-Path $realUser $d) (Join-Path $fakeUser $d) /E /NFL /NDL /NJH /NJS /NP | Out-Null
		}
	}
}
foreach ($kv in ($Env -split ';')) { if ($kv -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] } }
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$gargs = @("--path", "`"$proj`"", "--windowed", "--resolution", $Res)
	if ($Extra -ne "") { $gargs += ($Extra -split " ") }
	$gargs += @("-s", $Script, "--audio-driver", "Dummy", "--log-file", "`"$Out`"")
	if (Test-Path $Out) { Remove-Item $Out -Force }
	$code = Invoke-GodotHidden -Exe $godot -ArgLine ($gargs -join " ") -WorkDir $proj -TimeoutSec $Timeout
	Write-Host "cikis kodu: $code"
} finally { $env:APPDATA = $saved }
