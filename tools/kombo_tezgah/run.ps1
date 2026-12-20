param(
	[string[]]$Aralik = @("1-70", "71-140", "141-210"),
	[double]$Sure = 5,
	[double]$Can = 150,
	[string]$Out = ""
)
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$tmp = Join-Path $env:TEMP "kombo_tezgah"
New-Item -ItemType Directory -Force $tmp | Out-Null
if ($Out -eq "") { $Out = Join-Path $tmp "kombo_pay.tsv" }
$env:TEST_FILE = "res://tools/kombo_tezgah/kombo_pay.gd"
$env:KOMBO_SURE = "$Sure"
$env:KOMBO_CAN = "$Can"
$Aralik = @($Aralik | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })
$procs = @()
$i = 0
foreach ($a in $Aralik) {
	$env:KOMBO_ARALIK = $a
	$e = Join-Path $tmp "err_$i.txt"
	$o = Join-Path $tmp "out_$i.txt"
	$l = Join-Path $tmp "log_$i.log"
	$procs += Start-Process -FilePath $godot -ArgumentList @("--headless", "--path", "`"$proj`"", "--log-file", "`"$l`"", "-s", "res://tools/enemy_rewrite/run_tests.gd") -NoNewWindow -PassThru -RedirectStandardOutput $o -RedirectStandardError $e
	$i++
}
$procs | ForEach-Object { $_.WaitForExit() }
$rows = @("n`ta`tb`toff_dps`ton_dps`toff_kps`ton_kps`toff_worst`ton_worst`toff_avg`ton_avg`tlive`tcombo_note_dps")
for ($k = 0; $k -lt $i; $k++) {
	$rows += Get-Content (Join-Path $tmp "err_$k.txt") -Encoding UTF8 | Where-Object { $_ -like "KOMBO*" } | ForEach-Object { $_.Substring(6) }
	Get-Content (Join-Path $tmp "err_$k.txt") -Encoding UTF8 | Where-Object { $_ -match "SCRIPT ERROR|Assertion" } | Select-Object -First 5 | ForEach-Object { "HATA[$k] $_" }
}
$rows | Set-Content -Path $Out -Encoding UTF8
"YAZILDI $Out satir=$($rows.Count - 1)"
