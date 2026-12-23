# _draw efektini GIZLI masaustunde pisirir (fx_bake_capture.gd + fx_bake_pack.py; madde 215 araci, gorunur pencere acmaz).
#   powershell -File tools/bake_draw_fx/bake.ps1 -Name matthew_fox_strike_a -Scene res://tools/fx_bake_src/fx_matthew_fox_strike.tscn -Dur 0.4 [-Texel 1.212] [-View 400] [-Fps 20] [-Seed 4242]
# Kilit: docs/.test_kilidi cagirana ait degil (kare yakalama ortak gecici dosya kullanmaz) ama GPU/pencere icin ayni kurala uy.
param([string]$Name, [string]$Scene, [double]$Dur, [double]$Texel = 1.212, [int]$View = 400, [int]$Fps = 20, [int]$Seed = 4242)
$tmp = Join-Path $env:TEMP "fxbake_$Name"
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
$envs = "BAKE_SCENE=$Scene;BAKE_DUR=$Dur;BAKE_FPS=$Fps;BAKE_TEXEL=$Texel;BAKE_VIEW=$View;BAKE_OUT=$tmp;BAKE_SEED=$Seed"
$log = "$tmp.log.txt"
& "$PSScriptRoot\run_hidden.ps1" -Script "res://tools/fx_bake_capture.gd" -Env $envs -Out $log -Res "$($View)x$($View)" -Timeout 120 -Extra "--fixed-fps $Fps"
Select-String -Path $log -Pattern "CAPTURED|SCRIPT ERROR|ERROR" | ForEach-Object { $_.Line }
python (Join-Path $PSScriptRoot "..\fx_bake_pack.py") $Name $tmp $Fps $Texel
