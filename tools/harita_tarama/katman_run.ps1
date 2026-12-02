# katman_bul.gd'yi gizli masaüstünde koşar. Kullanım: katman_run.ps1 "x,y,w,h" "x,y,w,h" ... (ilk argüman sahne=... olabilir)
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
. "$proj\tools\fps_micro\hidden_launch.ps1"
$log = Join-Path $PSScriptRoot 'out\katman_log.txt'
$code = Invoke-GodotHidden -Exe $godot -ArgLine "--path `"$proj`" --windowed --resolution 1280x720 --log-file `"$log`" -s tools/harita_tarama/katman_bul.gd -- $($args -join ' ')" -WorkDir $proj -TimeoutSec 600
Write-Output "cikis $code"
Select-String -Path $log -Pattern 'KATMAN|SCRIPT ERROR' -Encoding utf8 | ForEach-Object { Write-Output "  $($_.Line)" }
