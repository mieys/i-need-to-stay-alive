param([int[]]$Chars = @(3, 2, 17, 16, 11, 13), [int]$TimeoutSec = 150, [string]$Sat = "", [string]$Out = "kare", [switch]$Game)
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realUser = Join-Path $env:APPDATA "Godot\app_userdata\$appName"
$out = Join-Path $PSScriptRoot "out\$Out"
New-Item -ItemType Directory -Force $out | Out-Null
foreach ($cid in $Chars) {
	$tmp = Join-Path $env:TEMP "ruh_eli_renk_$cid"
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
	$env:RE_DIR = $out
	$env:RE_CHAR = "$cid"
	$env:RE_SAT = $Sat
	$env:RE_GAME = $(if ($Game) { "1" } else { "" })
	$log = Join-Path $tmp "log.txt"
	if (Test-Path $log) { Remove-Item $log -Force }
	$savedAppData = $env:APPDATA
	$env:APPDATA = $fakeRoot
	try {
		$argLine = "--path `"$proj`" --windowed --resolution 1920x1080 --audio-driver Dummy --log-file `"$log`" -s res://tools/proto_20261221/ruh_eli_renk/renk_cek.gd"
		$code = Invoke-GodotHidden -Exe $godot -ArgLine $argLine -WorkDir $proj -TimeoutSec $TimeoutSec
		Write-Host "karakter=$cid kod=$code"
	} finally {
		$env:APPDATA = $savedAppData
	}
	Get-Content $log | Select-String "SHOT|BITTI|SCRIPT ERROR|Parse Error" | Select-Object -First 10
}
