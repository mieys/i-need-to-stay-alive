# "Evde aile" fragman sahnesini (ev_aile.tscn, madde 794) GIZLI masaustunde Godot Movie Maker ile ceker (MJPEG+PCM AVI, sabit kare),
# sonra ev_aile_video.py ile H.264 MP4'e cevirir. APPDATA yalitilir (kullanicinin ayarlari kopyalanir, kayitlari degismez).
#   powershell -ExecutionPolicy Bypass -File tools/fragman/sahneler/ev_aile_video.ps1 [-Sec 45] [-Fps 30]
# Cikti: tools/fragman/sahneler/out/ev_aile.mp4
param([int]$Sec = 45, [int]$Fps = 30, [int]$TimeoutSec = 900)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tmp = Join-Path $env:TEMP "ev_aile_video"
New-Item -ItemType Directory -Force $tmp | Out-Null
$out = Join-Path $PSScriptRoot "out"
New-Item -ItemType Directory -Force $out | Out-Null
$avi = Join-Path $tmp "ev_aile.avi"
if (Test-Path $avi) { Remove-Item $avi -Force }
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
$log = Join-Path $tmp "log.txt"
if (Test-Path $log) { Remove-Item $log -Force }
$frames = $Sec * $Fps
$savedAppData = $env:APPDATA
$env:APPDATA = $fakeRoot
try {
	$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --write-movie `"$avi`" --fixed-fps $Fps --quit-after $frames --log-file `"$log`" res://tools/fragman/sahneler/ev_aile.tscn"
	$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
	Write-Host "kod=$code"
} finally {
	$env:APPDATA = $savedAppData
}
Get-Content $log | Select-String "ERROR|SCRIPT ERROR|WARNING: .*klibi" | Select-Object -First 20
if (-not (Test-Path $avi)) { Write-Host "AVI YOK"; exit 1 }
Write-Host ("AVI " + [math]::Round((Get-Item $avi).Length / 1MB, 1) + " MB")
python -I "$PSScriptRoot\ev_aile_video.py" "$avi" (Join-Path $out "ev_aile.mp4")
