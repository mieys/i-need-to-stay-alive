# Hikaye araçlarını GİZLİ masaüstünde koşar (pencere görünmez), kullanıcı verisi yalıtılır. Her koşunun kendi -Ad klasörü vardır; birkaçı aynı anda koşabilir.
#   -Betik res://tools/hikaye/kesif.gd  -Ad kesif  -Env "CAP_KARELER=ev:1160,740,3,60"
#   -Film: --write-movie ile sabit kare hızında ses dahil AVI yazar (-Sahne ile res sahnesi yerine yine -Betik kullanılır)
param([string]$Betik, [string]$Ad = "kosu", [string]$Out = "", [string[]]$Env = @(), [int]$TimeoutSec = 170, [switch]$Film, [int]$Fps = 30, [int]$W = 1920, [int]$H = 1080)
. "$PSScriptRoot\..\fps_micro\hidden_launch.ps1"
$godot = "$env:USERPROFILE\.ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$tmp = Join-Path $env:TEMP "hikaye\$Ad"
New-Item -ItemType Directory -Force $tmp | Out-Null
if (-not $Out) { $Out = Join-Path $tmp "out" }
New-Item -ItemType Directory -Force $Out | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$fakeRoot = Join-Path $tmp "appdata"
$fakeUser = Join-Path $fakeRoot "Godot\app_userdata\$appName"
New-Item -ItemType Directory -Force $fakeUser | Out-Null
foreach ($d in "vulkan", "shader_cache") {
	if ((Test-Path (Join-Path $realUser $d)) -and -not (Test-Path (Join-Path $fakeUser $d))) { robocopy (Join-Path $realUser $d) (Join-Path $fakeUser $d) /E /NFL /NDL /NJH /NJS /NP | Out-Null }
}
$log = Join-Path $Out "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$saved = $env:APPDATA
$env:APPDATA = $fakeRoot
$env:CAP_OUT = $Out
foreach ($e in $Env) { $i = $e.IndexOf("="); [Environment]::SetEnvironmentVariable($e.Substring(0, $i), $e.Substring($i + 1)) }
try {
	$args2 = "--path `"$proj`" --windowed --resolution ${W}x${H} --log-file `"$log`""
	if ($Film) { $args2 += " --write-movie `"$(Join-Path $tmp 'film.avi')`" --fixed-fps $Fps" } else { $args2 += " --audio-driver Dummy" }
	$code = Invoke-GodotHidden -Exe $godot -ArgLine "$args2 -s $Betik" -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Output "cikis $code"
} finally {
	$env:APPDATA = $saved
	foreach ($e in $Env) { $i = $e.IndexOf("="); [Environment]::SetEnvironmentVariable($e.Substring(0, $i), $null) }
}
