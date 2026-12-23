# run_tests.ps1'in PARALEL surumu: her isci kendi gecici klasorunde + kendi APPDATA'sinda (user://) kosar, isciler birbirini bozmaz.
#   powershell -ExecutionPolicy Bypass -File tools/enemy_rewrite/run_tests_parallel.ps1 [-Filter "*enemy*"] [-Files "a.gd,b.gd"] [-Workers 5] [-Out ozet.txt]
# Dusen / coken dosyalar sonda TEK BASINA bir kez daha kosulur: yine duserse FAIL, gecerse FLAKY yazilir (yuk ya da rastgelelik).
# Hata suzgeci run_tests.ps1 ile ayni. Bu dosya bilerek yalniz ASCII (PS 5.1 BOM derdi).
param(
	[string]$Filter = "test_*.gd",
	[string]$Files = "",
	[int]$Workers = 5,
	[string]$Out = "",
	[int]$TimeoutSec = 400,
	[switch]$NoRetry
)
$ErrorActionPreference = "Stop"
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$runRoot = Join-Path $env:TEMP ("paralel_test_" + $PID)
New-Item -ItemType Directory -Force $runRoot | Out-Null
$appName = "Temiz S$([char]0x00FC)r$([char]0x00FC)m"
$realAppData = $env:APPDATA
$realUser = Join-Path $realAppData "Godot\app_userdata\$appName"
Remove-Item env:ENEMY_WORLD -ErrorAction SilentlyContinue

if ($Files -ne "") {
	$list = @($Files -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })
} else {
	## Buyuk dosyalar once: uzun suren test sona kalip tek isciyi bekletmesin.
	$list = @(Get-ChildItem (Join-Path $proj "tests") -Filter $Filter | Where-Object { $_.Extension -eq ".gd" } | Sort-Object Length -Descending | ForEach-Object { $_.Name })
}

function Start-One([string]$name, [int]$slot) {
	$dir = Join-Path $runRoot "w$slot"
	$user = Join-Path $dir "appdata\Godot\app_userdata\$appName"
	New-Item -ItemType Directory -Force $user | Out-Null
	Get-ChildItem $user -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
	if (Test-Path $realUser) { Get-ChildItem $realUser -Filter "*.cfg" -File | ForEach-Object { Copy-Item $_.FullName (Join-Path $user $_.Name) -Force } }
	$env:TEST_FILE = "res://tests/$name"
	$env:APPDATA = Join-Path $dir "appdata"
	$o = Join-Path $dir "$name.out.txt"; $e = Join-Path $dir "$name.err.txt"
	try {
		$p = Start-Process -FilePath $godot -ArgumentList @("--headless", "--path", "`"$proj`"", "--log-file", "`"$dir\godot.log`"", "-s", "res://tools/enemy_rewrite/run_tests.gd") -NoNewWindow -PassThru -RedirectStandardOutput $o -RedirectStandardError $e
	} finally { $env:APPDATA = $realAppData }
	$null = $p.Handle
	return @{ P = $p; Name = $name; Slot = $slot; Err = $e; T0 = Get-Date }
}

function Read-One($job, [bool]$timedOut) {
	$r = @{ Name = $job.Name; Ran = 0; Bad = [ordered]@{}; Crash = ""; Sec = [int]((Get-Date) - $job.T0).TotalSeconds }
	if ($timedOut) { $r.Crash = "zaman asimi"; return $r }
	$cur = ""; $done = $false
	foreach ($l in @(Get-Content $job.Err -Encoding UTF8 -ErrorAction SilentlyContinue)) {
		if ($l -match '^RUN (.+)$') { $cur = $Matches[1]; continue }
		if ($l -match '^TESTFILE_DONE \S+ (\d+)') { $r.Ran = [int]$Matches[1]; $done = $true; continue }
		if ($l -match 'Assertion failed|SCRIPT ERROR|Parse Error') {
			if ($l -match 'current_scene' -or $l -match 'invalid UID') { continue }
			$key = if ($cur -ne "") { $cur } else { $job.Name + "::(yukleme)" }
			if (-not $r.Bad.Contains($key)) { $r.Bad[$key] = $l.Trim() }
		}
	}
	if (-not $done) { $r.Crash = "bitmedi, son: $cur" }
	return $r
}

function Invoke-Set([string[]]$names, [int]$n) {
	$queue = New-Object System.Collections.Queue
	$names | ForEach-Object { $queue.Enqueue($_) }
	$slots = @{}; $res = @()
	try {
		while ($queue.Count -gt 0 -or $slots.Count -gt 0) {
			for ($s = 0; $s -lt $n; $s++) {
				if ($slots.ContainsKey($s)) {
					$j = $slots[$s]
					if ($j.P.HasExited) { $res += Read-One $j $false; $slots.Remove($s) }
					elseif (((Get-Date) - $j.T0).TotalSeconds -gt $TimeoutSec) { $j.P.Kill(); $j.P.WaitForExit(); $res += Read-One $j $true; $slots.Remove($s) }
				}
				if (-not $slots.ContainsKey($s) -and $queue.Count -gt 0) { $slots[$s] = Start-One $queue.Dequeue() $s }
			}
			Start-Sleep -Milliseconds 100
		}
	} finally { foreach ($j in $slots.Values) { if (-not $j.P.HasExited) { $j.P.Kill() } } }
	return $res
}

$t0 = Get-Date
$first = @(Invoke-Set $list $Workers)
$lines = @(); $flaky = @(); $crashed = 0; $failed = 0
$ran = ($first | ForEach-Object { $_.Ran } | Measure-Object -Sum).Sum
$suspect = @($first | Where-Object { $_.Bad.Count -gt 0 -or $_.Crash -ne "" })
foreach ($r in $suspect) {
	$again = $null
	if (-not $NoRetry) { $again = @(Invoke-Set @($r.Name) 1)[0] }
	$final = if ($again) { $again } else { $r }
	if ($final.Crash -ne "") { $crashed++; $lines += "CRASH $($final.Name) ($($final.Crash))" }
	foreach ($k in $final.Bad.Keys) { $failed++; $lines += "FAIL $k : $($final.Bad[$k])" }
	if ($again) { foreach ($k in $r.Bad.Keys) { if (-not $again.Bad.Contains($k)) { $flaky += "FLAKY $k : $($r.Bad[$k])" } } }
	if ($again -and $r.Crash -ne "" -and $again.Crash -eq "") { $flaky += "FLAKY $($r.Name) (ilk kosu: $($r.Crash))" }
}
$slow = ($first | Sort-Object { $_.Sec } -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Name)=$($_.Sec)s" }) -join " "
$summary = "TESTS_SUMMARY files=$($list.Count) ran=$ran failed_tests=$failed crashed_files=$crashed flaky=$($flaky.Count) sec=$([int]((Get-Date) - $t0).TotalSeconds) workers=$Workers"
$all = @($summary) + ($lines | Sort-Object) + ($flaky | Sort-Object) + @("SLOW $slow", "LOGS $runRoot")
$all
if ($Out -ne "") { $all | Set-Content -Path $Out -Encoding UTF8 }
