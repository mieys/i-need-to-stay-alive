# Melek R sayfalarini yeniden pisirir (tools/fx_bake.ps1'in gizli masaustu surumu), .tres uid'lerini korur
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\..\fps_micro\hidden_launch.ps1"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$savedApp = $env:APPDATA
$fake = Join-Path $env:TEMP "melek_ulti\appdata"
New-Item -ItemType Directory -Force $fake | Out-Null
$jobs = @(
	@("melek_holy_back", "res://tools/fx_bake_src/holy_back.tscn", "1.45"),
	@("melek_holy_front", "res://tools/fx_bake_src/holy_front.tscn", "1.45"),
	@("melek_ascend_wings", "res://tools/fx_bake_src/fx_melek_ascend.tscn", "1.95")
)
foreach ($j in $jobs) {
	$tmp = Join-Path $env:TEMP "fxbake_$($j[0])"
	if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
	$env:BAKE_SCENE = $j[1]; $env:BAKE_DUR = $j[2]; $env:BAKE_FPS = "20"; $env:BAKE_TEXEL = "1.212"; $env:BAKE_VIEW = "400"; $env:BAKE_OUT = $tmp
	$tres = Join-Path $proj "assets\fx\baked\$($j[0])_frames.tres"
	$uid = [regex]::Match([IO.File]::ReadAllText($tres), 'format=3 (uid="[^"]+")').Groups[1].Value
	$env:APPDATA = $fake
	try { $code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 400x400 --fixed-fps 20 --audio-driver Dummy --log-file `"$tmp.log`" -s tools/fx_bake_capture.gd" -WorkDir $proj -TimeoutSec 180 }
	finally { $env:APPDATA = $savedApp }
	Select-String -Path "$tmp.log" -Pattern 'CAPTURED|SCRIPT ERROR|Parse Error' | ForEach-Object { $_.Line }
	python (Join-Path $proj "tools\fx_bake_pack.py") $j[0] $tmp 20 1.212
	if ($uid) { [IO.File]::WriteAllText($tres, [IO.File]::ReadAllText($tres).Replace('format=3]', "format=3 $uid]")) }
}
