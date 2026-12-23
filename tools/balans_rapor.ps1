# BALANS RAPORU (2026-10-11): oyunun yazdigi koşu kayitlarini (balance_log.gd -> kosular.jsonl) okuyup docs/balans/rapor.md uretir.
#   powershell -ExecutionPolicy Bypass -File tools/balans_rapor.ps1 [-Girdi <klasor>,...] [-Rev N] [-MinKosu 3] [-MinSure 60]
# Okunan yerler: %APPDATA%\Godot\app_userdata\Temiz Sürüm\balans\*.jsonl (kendi + host'ta toplanan arkadas kayitlari),
#   docs\balans\gelen\*.jsonl (arkadasin elle yolladigi dosyalar) ve -Girdi ile verilenler. Ayni run_id bir kez sayilir.
# Varsayilan: yalnizca EN SON BALANCE_REV (balance_log.gd) - eski denge verisi yeni dengeyi yaniltmasin. -Rev ile baska revizyon.
param(
	[string[]]$Girdi = @(),
	[int]$Rev = -1,
	[int]$MinKosu = 3,
	[double]$MinSure = 60,
	[string]$Out = ""
)
$ErrorActionPreference = "Stop"
$proj = (Resolve-Path "$PSScriptRoot\..").Path
if ($Out -eq "") { $Out = Join-Path $proj "docs\balans\rapor.md" }
$gelen = Join-Path $proj "docs\balans\gelen"
New-Item -ItemType Directory -Force $gelen | Out-Null
$dirs = @((Join-Path $env:APPDATA "Godot\app_userdata\Temiz Sürüm\balans"), $gelen) + $Girdi

$all = New-Object System.Collections.ArrayList
$seen = @{}
## Madde 623: unvanlar isme döndü - eski kayıtların char_name'i yeni isme çevrilir (aynı karakter iki satıra bölünmesin).
$eskiAd = @{ "Büyücü Kız" = "Lyra"; "Assasin Çocuk" = "Felix"; "Kestrel" = "Felix"; "Şovalye Adam" = "Aldric"; "Korsan" = "Flint"; "Melek" = "Seraphine";
	"Necromancer" = "Morgana"; "Shaman" = "Ulric"; "Vampir Çocuk" = "Damian"; "Nox" = "Damian"; "Cadı" = "Hazel" }
$files = 0
foreach ($d in $dirs) {
	if (-not (Test-Path $d)) { continue }
	foreach ($f in (Get-ChildItem $d -Filter *.jsonl -File)) {
		$files++
		foreach ($line in (Get-Content $f.FullName -Encoding UTF8)) {
			if ($line.Trim() -eq "") { continue }
			try { $r = $line | ConvertFrom-Json } catch { continue }
			if (-not $r.run_id -or $seen.ContainsKey($r.run_id)) { continue }
			$seen[$r.run_id] = 1
			if ($r.char_name -and $eskiAd.ContainsKey([string]$r.char_name)) { $r.char_name = $eskiAd[[string]$r.char_name] } ## madde 623: eski unvanlı kayıtlar yeni isimle gruplanır
			[void]$all.Add($r)
		}
	}
}
if ($all.Count -eq 0) { Write-Host "Hic koşu kaydi yok. Once oyunu oyna (koşu >= 30 sn) ya da arkadasinin kosular.jsonl dosyasini $gelen klasorune koy."; exit 0 }

$maxRev = ($all | Measure-Object -Property rev -Maximum).Maximum
if ($Rev -lt 0) { $Rev = [int]$maxRev }
$runs = @($all | Where-Object { [int]$_.rev -eq $Rev -and [double]$_.time -ge $MinSure })
$other = $all.Count - $runs.Count
$o = New-Object System.Collections.Generic.List[string]
function P([string]$s) { $o.Add($s) }
function Med($xs) { $a = @($xs | Sort-Object); if ($a.Count -eq 0) { return 0.0 }; $m = [int][math]::Floor($a.Count / 2); if ($a.Count % 2) { return [double]$a[$m] } else { return ([double]$a[$m - 1] + [double]$a[$m]) / 2 } }
function Avg($xs) { $a = @($xs); if ($a.Count -eq 0) { return 0.0 }; return ($a | Measure-Object -Average).Average }
function F1($x) { return ([double]$x).ToString("0.0", [Globalization.CultureInfo]::InvariantCulture) }
function F2($x) { return ([double]$x).ToString("0.00", [Globalization.CultureInfo]::InvariantCulture) }
function Props($obj) { if ($null -eq $obj) { return @() } else { return @($obj.PSObject.Properties) } }

if ($runs.Count -eq 0) { Write-Host "Revizyon $Rev icin $MinSure sn'den uzun koşu yok (toplam kayit: $($all.Count))."; exit 0 }

P "# Balans raporu"
P ""
P ("Uretildi: {0} | Revizyon: {1} | Analiz edilen koşu: {2} (baska revizyon/kisa koşu: {3}) | Oyuncu: {4} | Dosya: {5}" -f (Get-Date -Format "yyyy-MM-dd HH:mm"), $Rev, $runs.Count, $other, (@($runs | ForEach-Object { $_.player } | Sort-Object -Unique).Count), $files)
P ""
P "> Kucuk orneklem uyarisi: **az veri** isaretli satirlar $MinKosu koşudan azdir, yorumlama. Silah hasari yalniz etiketli kaynaklari (silahlar) kapsar; yetenek hasari "s:" kaynaklari (asagida "Yetenek hasari"), efsun/etiketsiz hasar **diger** altindadir."
P ""

# ---- Karakterler ----
$flags = New-Object System.Collections.Generic.List[string]
$overallTier = Avg ($runs | ForEach-Object { [double]$_.tier })
$charRows = @()
foreach ($g in ($runs | Group-Object char_name)) {
	$rs = @($g.Group)
	$dps = Avg ($rs | ForEach-Object { [double]$_.dealt / [math]::Max(1.0, [double]$_.time) })
	$charRows += [pscustomobject]@{
		Ad = $g.Name; N = $rs.Count
		Tier = Avg ($rs | ForEach-Object { [double]$_.tier }); MaxTier = ($rs | Measure-Object -Property tier -Maximum).Maximum
		Sure = Avg ($rs | ForEach-Object { [double]$_.time }); Kill = Avg ($rs | ForEach-Object { [double]$_.kills })
		Dps = $dps; Taken = Avg ($rs | ForEach-Object { [double]$_.taken / [math]::Max(1.0, [double]$_.time) })
		Zafer = @($rs | Where-Object { $_.victory }).Count
	}
}
$medDps = Med ($charRows | Where-Object { $_.N -ge $MinKosu } | ForEach-Object { $_.Dps })
P "## Karakterler"
P ""
P "| Karakter | Koşu | Ort. kademe | En yuksek | Ort. sure (dk) | Ort. kill | Hasar/sn | Alinan/sn | Zafer | Not |"
P "|---|---|---|---|---|---|---|---|---|---|"
foreach ($c in ($charRows | Sort-Object Tier -Descending)) {
	$note = ""
	if ($c.N -lt $MinKosu) { $note = "az veri" }
	else {
		$ratio = if ($medDps -gt 0) { $c.Dps / $medDps } else { 1 }
		if ($ratio -ge 1.5) { $note = "HASARI YUKSEK (x$(F2 $ratio) medyan)"; $flags.Add("Karakter **$($c.Ad)**: hasar/sn medyanin x$(F2 $ratio) kati.") }
		elseif ($ratio -le 0.6) { $note = "hasari dusuk (x$(F2 $ratio))"; $flags.Add("Karakter **$($c.Ad)**: hasar/sn medyanin x$(F2 $ratio) kati (zayif olabilir).") }
		if ($c.Tier - $overallTier -ge 1.5) { $note += " ILERLEME YUKSEK"; $flags.Add("Karakter **$($c.Ad)**: ortalama kademe $(F1 $c.Tier) (genel $(F1 $overallTier)).") }
		elseif ($overallTier - $c.Tier -ge 1.5) { $note += " ilerleme dusuk"; $flags.Add("Karakter **$($c.Ad)**: ortalama kademe $(F1 $c.Tier) (genel $(F1 $overallTier)) - zayif olabilir.") }
	}
	P ("| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} |" -f $c.Ad, $c.N, (F1 $c.Tier), $c.MaxTier, (F1 ($c.Sure / 60)), (F1 $c.Kill), (F1 $c.Dps), (F1 $c.Taken), $c.Zafer, $note.Trim())
}
P ""

# ---- Silahlar ----
## 2026-11-14: hasar/sn artik silahin EDINILDIGI andan itibaren hesaplanir (got_weapons; baslangic silahi = 0. sn) ve ayrica saldiri gucune (AP) bolunur.
## Eski hesap tum koşu suresine bolunuyordu: gec alinan silahlar (pompali ort. 11.8 dk, tufek 12.5 dk) sahte "zayif" cikiyordu. Isaretler (COK GUCLU/zayif) artik
## "hasar/sn / AP" oranina bakar: yuksek APli karakter (Matthew AP 270) silahi guclu gosteremez. AP = koşu SONU degeri (yaklasik; uzun koşuda AP'yi olduğundan
## yuksek, oranı dusuk gosterir).
$wAgg = @{}
foreach ($r in $runs) {
	$time = [math]::Max(1.0, [double]$r.time)
	$ap = [double]$r.stats.ap
	$acq = @{}
	foreach ($e in @($r.got_weapons)) { if ($e -and $e.Count -ge 2) { $ek = [string]$e[0]; if (-not $acq.ContainsKey($ek)) { $acq[$ek] = [double]$e[1] } } }
	$first = $true
	foreach ($w in @($r.weapons)) {
		$k = [string]$w.k
		if ($k -eq "") { continue }
		if (-not $wAgg.ContainsKey($k)) { $wAgg[$k] = [pscustomobject]@{ K = $k; N = 0; Dmg = 0.0; Dur = 0.0; Hits = 0; Crits = 0; Start = 0; StartTier = 0.0; Ratios = (New-Object System.Collections.ArrayList) } }
		$a = $wAgg[$k]
		if ($first) { $a.Start++; $a.StartTier += [double]$r.tier; $first = $false }
		$t0 = if ($acq.ContainsKey($k)) { $acq[$k] } else { 0.0 }
		$dur = $time - $t0
		if ($dur -lt 60.0) { continue } ## son saniyelerde alinan silah: olcum gurultusu
		$row = $null
		foreach ($p in (Props $r.by_src)) { if ($p.Name -eq "w:$k") { $row = $p.Value } }
		$dmg = 0.0
		if ($row) { $dmg = [double]$row[0]; $a.Hits += [int]$row[1]; $a.Crits += [int]$row[2] }
		$a.N++; $a.Dmg += $dmg; $a.Dur += $dur
		if ($ap -gt 0) { [void]$a.Ratios.Add(($dmg / $dur) / $ap) }
	}
}
$wRows = @($wAgg.Values | Where-Object { $_.N -gt 0 } | ForEach-Object {
	$_ | Add-Member -PassThru -NotePropertyName Dps -NotePropertyValue ($_.Dmg / $_.Dur) |
		Add-Member -PassThru -NotePropertyName DpsAp -NotePropertyValue (Med $_.Ratios)
})
$medW = Med ($wRows | Where-Object { $_.N -ge $MinKosu } | ForEach-Object { $_.DpsAp })
P "## Silahlar"
P ""
P "Hasar/sn = silahin **edinildigi andan itibaren** verdigi etiketli hasar / sahip olunan sure (baslangic silahi koşu basindan; 60 sn'den kisa sahiplik atlanir). **Hasar/sn ÷ AP** (koşu basina oranlarin MEDYANI: tek aykiri koşu ortalamayi bozmasin) = ayni deger koşu sonu saldiri gucune bolunmus (AP yaklasik: koşu sonu degeri) - yuksek APli karakter silahi guclu gostermesin diye isaretler bu orana bakar. Aralik = koşu basina en dusuk-en yuksek oran: genis aralik = silahtan cok karaktere/eşyaya bagli. Esik yalniz yon gosterir."
P ""
P "| Silah | Koşu | Hasar/sn | Hasar/sn ÷ AP | Medyana oran | Aralik (÷AP) | Kritik % | Baslangic silahi iken ort. kademe | Not |"
P "|---|---|---|---|---|---|---|---|---|"
foreach ($w in ($wRows | Sort-Object DpsAp -Descending)) {
	$ratio = if ($medW -gt 0) { $w.DpsAp / $medW } else { 1 }
	$crit = if ($w.Hits -gt 0) { 100.0 * $w.Crits / $w.Hits } else { 0 }
	$st = if ($w.Start -gt 0) { F1 ($w.StartTier / $w.Start) } else { "-" }
	$rng = if ($w.Ratios.Count -gt 0) { "{0}-{1}" -f (F2 (($w.Ratios | Measure-Object -Minimum).Minimum)), (F2 (($w.Ratios | Measure-Object -Maximum).Maximum)) } else { "-" }
	$note = ""
	if ($w.N -lt $MinKosu) { $note = "az veri" }
	elseif ($ratio -ge 1.6) { $note = "COK GUCLU?"; $flags.Add("Silah **$($w.K)**: hasar/sn÷AP medyanin x$(F2 $ratio) kati.") }
	elseif ($ratio -le 0.5) { $note = "zayif?"; $flags.Add("Silah **$($w.K)**: hasar/sn÷AP medyanin x$(F2 $ratio) kati (zayif olabilir).") }
	P ("| {0} | {1} | {2} | {3} | x{4} | {5} | {6} | {7} | {8} |" -f $w.K, $w.N, (F1 $w.Dps), (F2 $w.DpsAp), (F2 $ratio), $rng, (F1 $crit), $st, $note)
}
P ""

# ---- Yetenekler (s:<karakter>_<yetenek> / s:evo_<evrim alani>) ----
$sAgg = @{}
foreach ($r in $runs) {
	$time = [math]::Max(1.0, [double]$r.time)
	foreach ($p in (Props $r.by_src)) {
		if (-not $p.Name.StartsWith("s:")) { continue }
		$key = $r.char_name + "|" + $p.Name.Substring(2)
		if (-not $sAgg.ContainsKey($key)) { $sAgg[$key] = [pscustomobject]@{ Char = [string]$r.char_name; Ad = $p.Name.Substring(2); N = 0; Dmg = 0.0; Time = 0.0; Hits = 0; Crits = 0; Dealt = 0.0 } }
		$a = $sAgg[$key]
		$a.N++; $a.Time += $time; $a.Dmg += [double]$p.Value[0]; $a.Hits += [int]$p.Value[1]; $a.Crits += [int]$p.Value[2]; $a.Dealt += [double]$r.dealt
	}
}
P "## Yetenek hasari"
P ""
P "Q/E/R, pasifler, evrimler, evcil hayvan/totem/golem hasari. Kaynak adi = s:<karakter>_<yetenek> (evrim alanlari s:evo_<alan>). **Pay %** = o yetenegin, onu kullanan koşulardaki toplam hasarin payi."
P ""
P "| Karakter | Yetenek | Koşu | Hasar/sn | Pay % | Vurus | Kritik % |"
P "|---|---|---|---|---|---|---|"
foreach ($a in ($sAgg.Values | Sort-Object Char, { -$_.Dmg })) {
	$share = if ($a.Dealt -gt 0) { 100.0 * $a.Dmg / $a.Dealt } else { 0 }
	$crit = if ($a.Hits -gt 0) { 100.0 * $a.Crits / $a.Hits } else { 0 }
	P ("| {0} | {1} | {2} | {3} | {4} | {5} | {6} |" -f $a.Char, $a.Ad, $a.N, (F1 ($a.Dmg / $a.Time)), (F1 $share), $a.Hits, (F1 $crit))
	if ($a.N -ge $MinKosu -and $share -ge 60) { $flags.Add("Yetenek **$($a.Char)/$($a.Ad)**: karakterin hasarinin %$(F1 $share)'i tek yetenekten.") }
}
if ($sAgg.Count -eq 0) { P "(Henuz yetenek etiketli kayit yok - yeni surumle oynanan koşular gerekir.)" }
P ""

# ---- Destek: iyilestirme / kalkan / engellenen hasar (rev 401+: gain / prevented; eski kayitlarda alan yok) ----
$dRuns = @($runs | Where-Object { $null -ne $_.gain })
P "## Destek"
P ""
if ($dRuns.Count -eq 0) { P "(Destek kaydi olan koşu yok: rev 401 oncesi kayitlarda alan yok.)" } else {
	P "Oyuncunun KENDI kaynaklarinin (yetenek, pasif, evcil, esya) verdigi can ve kalkan (kendine + takim arkadasina, dolu cana tasan kisim sayilmaz) ve engelledigi hasar. Dakika basina ortalama."
	P ""
	P "| Karakter | Koşu | Can/dk | Kalkan/dk | Engellenen/dk |"
	P "|---|---|---|---|---|"
	foreach ($g in ($dRuns | Group-Object char_name | Sort-Object Name)) {
		$heal = @(); $shield = @(); $prev = @()
		foreach ($r in $g.Group) {
			$min = [math]::Max(1.0, [double]$r.time / 60.0)
			$h = 0.0; $s = 0.0; $pv = 0.0
			foreach ($p in (Props $r.gain)) { $h += [double]$p.Value[0]; $s += [double]$p.Value[1] }
			foreach ($p in (Props $r.prevented)) { $pv += [double]$p.Value }
			$heal += $h / $min; $shield += $s / $min; $prev += $pv / $min
		}
		P ("| {0} | {1} | {2} | {3} | {4} |" -f $g.Name, $g.Count, (F1 (Avg $heal)), (F1 (Avg $shield)), (F1 (Avg $prev)))
	}
}
P ""

# ---- Hasar kaynaklari / kapsama ----
$srcTotal = @{}
foreach ($r in $runs) { foreach ($p in (Props $r.by_src)) { if (-not $srcTotal.ContainsKey($p.Name)) { $srcTotal[$p.Name] = 0.0 }; $srcTotal[$p.Name] += [double]$p.Value[0] } }
$sumAll = ($srcTotal.Values | Measure-Object -Sum).Sum
P "## Hasar kaynaklari (tum koşular)"
P ""
P "| Kaynak | Toplam hasar | Pay % |"
P "|---|---|---|"
foreach ($k in ($srcTotal.Keys | Sort-Object { -$srcTotal[$_] } | Select-Object -First 15)) { P ("| {0} | {1} | {2} |" -f $k, (F1 $srcTotal[$k]), (F1 (100.0 * $srcTotal[$k] / [math]::Max(1.0, $sumAll)))) }
$dig = if ($srcTotal.ContainsKey("diger")) { 100.0 * $srcTotal["diger"] / [math]::Max(1.0, $sumAll) } else { 0 }
P ""
P ("Etiketsiz (**diger**) hasar payi: %{0}. Yetenekler artik s: etiketli; kalan diger = efsun/etiketsiz kaynak (yuksekse yeni bir take_damage cagrisini etiketle)." -f (F1 $dig))
P ""

# ---- Kademe duvari ve olum sebebi ----
$dead = @($runs | Where-Object { $_.dead })
P "## Ölüm kademeleri ve sebepleri"
P ""
P ("Ölen koşu: {0} / {1}. (Menuden cikilan koşular 'ölmedi' sayilir.)" -f $dead.Count, $runs.Count)
P ""
P "| Kademe | Ölüm | Pay % | En sık öldüren |"
P "|---|---|---|---|"
foreach ($g in ($dead | Group-Object tier | Sort-Object { [int]$_.Name })) {
	$top = ($g.Group | Group-Object killer | Sort-Object Count -Descending | Select-Object -First 2 | ForEach-Object { "$($_.Name) ($($_.Count))" }) -join ", "
	P ("| {0} | {1} | {2} | {3} |" -f $g.Name, $g.Count, (F1 (100.0 * $g.Count / [math]::Max(1, $dead.Count))), $top)
	if ($dead.Count -ge 5 -and $g.Count / $dead.Count -ge 0.35) { $flags.Add("Kademe **$($g.Name)**: ölümlerin %$(F1 (100.0 * $g.Count / $dead.Count))'i burada (duvar olabilir).") }
}
P ""
$takenAgg = @{}
foreach ($r in $runs) { foreach ($p in (Props $r.taken_by)) { if (-not $takenAgg.ContainsKey($p.Name)) { $takenAgg[$p.Name] = 0.0 }; $takenAgg[$p.Name] += [double]$p.Value } }
$takenSum = ($takenAgg.Values | Measure-Object -Sum).Sum
P "### Alinan hasarin kaynagi (yaratik ailesi)"
P ""
P "| Yaratık | Alınan hasar | Pay % |"
P "|---|---|---|"
foreach ($k in ($takenAgg.Keys | Sort-Object { -$takenAgg[$_] } | Select-Object -First 12)) { P ("| {0} | {1} | {2} |" -f $k, (F1 $takenAgg[$k]), (F1 (100.0 * $takenAgg[$k] / [math]::Max(1.0, $takenSum)))) }
P ""

# ---- Esyalar ----
$itemAgg = @{}
foreach ($r in $runs) { foreach ($it in (@($r.items) | Sort-Object -Unique)) { if ($it) { if (-not $itemAgg.ContainsKey($it)) { $itemAgg[$it] = New-Object System.Collections.ArrayList }; [void]$itemAgg[$it].Add([double]$r.tier) } } }
P "## Eşyalar (sahip olunan koşu vs olmayan ortalama kademe)"
P ""
P "| Eşya | Koşu | Ort. kademe (sahip) | Ort. kademe (olmayan) | Fark |"
P "|---|---|---|---|---|"
$iRows = @()
foreach ($k in $itemAgg.Keys) {
	$n = $itemAgg[$k].Count
	if ($n -lt $MinKosu -or ($runs.Count - $n) -lt $MinKosu) { continue }
	$with = Avg $itemAgg[$k]
	$sumWith = ($itemAgg[$k] | Measure-Object -Sum).Sum
	$without = (($runs | ForEach-Object { [double]$_.tier } | Measure-Object -Sum).Sum - $sumWith) / ($runs.Count - $n)
	$iRows += [pscustomobject]@{ K = $k; N = $n; With = $with; Without = $without; D = $with - $without }
}
foreach ($i in ($iRows | Sort-Object D -Descending)) { P ("| {0} | {1} | {2} | {3} | {4} |" -f $i.K, $i.N, (F1 $i.With), (F1 $i.Without), (F2 $i.D)) }
if ($iRows.Count -eq 0) { P "| (yeterli veri yok) | | | | |" }
P ""
P "> Esya 'sebep' degil 'iyi koşunun gostergesi' de olabilir (iyi koşular daha cok esya alir) - fark buyukse yine de bakmaya deger."
P ""

# ---- Olum zamani, kalkan, evcil hayvan, edinme zamani (rev 15+ kayitlari; eski kayitlarda alanlar yok) ----
$withDeath = @($runs | Where-Object { $null -ne $_.death_t -and [double]$_.death_t -ge 0 })
P "## Ölüm zamanı (kalıcı ölümün koşu dakikası)"
P ""
if ($withDeath.Count -eq 0) { P "(Bu revizyonda ölüm zamanı kayıtlı koşu yok.)" } else {
	P "| Karakter | Koşu | Ort. ölüm (dk) | Ort. ölüm kademesi | Ort. yere düşüş |"
	P "|---|---|---|---|---|"
	foreach ($g in ($withDeath | Group-Object char_name | Sort-Object Name)) {
		$dt = $g.Group | ForEach-Object { [double]$_.death_t / 60.0 }
		$dk = $g.Group | ForEach-Object { [double]$_.death_tier }
		$dn = $g.Group | ForEach-Object { @($_.downs).Count }
		P ("| {0} | {1} | {2} | {3} | {4} |" -f $g.Name, $g.Count, (F1 (Avg $dt)), (F1 (Avg $dk)), (F1 (Avg $dn)))
	}
	## Takım içi sıra: aynı zamanda biten koşularda ilk düşenden son düşene kaç sn geçti (çöküş hızı).
	$byTeam = $withDeath | Where-Object { $_.team -gt 1 } | Group-Object { [math]::Round([double]$_.time) }
	foreach ($tg in ($byTeam | Where-Object { $_.Count -ge 2 })) {
		$ts = @($tg.Group | ForEach-Object { [double]$_.death_t } | Sort-Object)
		P ""
		P ("Takım ({0} kişi, koşu {1} dk): ilk ölüm {2} dk, son ölüm {3} dk -> çöküş {4} sn." -f $tg.Count, (F1 ([double]$tg.Name / 60.0)), (F1 ($ts[0] / 60.0)), (F1 ($ts[-1] / 60.0)), (F1 ($ts[-1] - $ts[0])))
	}
}
P ""
$withShield = @($runs | Where-Object { $_.shield })
P "## Kalkan türü"
P ""
if ($withShield.Count -eq 0) { P "(Kalkan türü kayıtlı koşu yok.)" } else {
	P "| Kalkan | Koşu | Ort. kademe | Ort. alınan/sn | Ort. geliştirme |"
	P "|---|---|---|---|---|"
	foreach ($g in ($withShield | Group-Object shield | Sort-Object Name)) {
		$tk = $g.Group | ForEach-Object { [double]$_.taken / [math]::Max(1.0, [double]$_.time) }
		$up = $g.Group | ForEach-Object { (@($_.shield_ups) | Measure-Object -Sum).Sum }
		P ("| {0} | {1} | {2} | {3} | {4} |" -f $g.Name, $g.Count, (F1 (Avg ($g.Group | ForEach-Object { [double]$_.tier }))), (F1 (Avg $tk)), (F1 (Avg $up)))
	}
}
P ""
$withPet = @($runs | Where-Object { $null -ne $_.pet })
P "## Evcil hayvan"
P ""
if ($withPet.Count -eq 0) { P "(Evcil hayvan kayıtlı koşu yok.)" } else {
	P "| Evcil | Koşu | Ort. kademe | Ort. hasar/sn |"
	P "|---|---|---|---|"
	foreach ($g in ($withPet | Group-Object { if ($_.pet) { $_.pet } else { "(yok)" } } | Sort-Object Name)) {
		P ("| {0} | {1} | {2} | {3} |" -f $g.Name, $g.Count, (F1 (Avg ($g.Group | ForEach-Object { [double]$_.tier }))), (F1 (Avg ($g.Group | ForEach-Object { [double]$_.dealt / [math]::Max(1.0, [double]$_.time) }))))
	}
}
P ""
$withSpirit = @($runs | Where-Object { $null -ne $_.spirit })
P "## Ruhani büyü"
P ""
if ($withSpirit.Count -eq 0) { P "(Ruhani büyü kayıtlı koşu yok - rev 167 öncesi kayıtlarda alan yok.)" } else {
	P "| Ruhani | Koşu | Ort. kademe | Ort. hasar/sn |"
	P "|---|---|---|---|"
	foreach ($g in ($withSpirit | Group-Object { if ($_.spirit) { $_.spirit } else { "(yok)" } } | Sort-Object Name)) {
		P ("| {0} | {1} | {2} | {3} |" -f $g.Name, $g.Count, (F1 (Avg ($g.Group | ForEach-Object { [double]$_.tier }))), (F1 (Avg ($g.Group | ForEach-Object { [double]$_.dealt / [math]::Max(1.0, [double]$_.time) }))))
	}
}
P ""
$gotW = @{}
foreach ($r in $runs) { foreach ($e in @($r.got_weapons)) { if ($e -and $e.Count -ge 2) { $k = [string]$e[0]; if (-not $gotW.ContainsKey($k)) { $gotW[$k] = New-Object System.Collections.ArrayList }; [void]$gotW[$k].Add([double]$e[1] / 60.0) } } }
P "## Silah edinme zamanı"
P ""
if ($gotW.Count -eq 0) { P "(Edinme zamanı kayıtlı koşu yok.)" } else {
	P "Çözünürlük ~5 sn. Edinme sayısı = kaç kopya alındığı (aynı silahı birden çok almak dahil)."
	P ""
	P "| Silah | Edinilen | Ort. edinme (dk) | En erken (dk) |"
	P "|---|---|---|---|"
	foreach ($k in ($gotW.Keys | Sort-Object)) { P ("| {0} | {1} | {2} | {3} |" -f $k, $gotW[$k].Count, (F1 (Avg $gotW[$k])), (F1 (($gotW[$k] | Measure-Object -Minimum).Minimum))) }
}
P ""

# ---- Altin ve asist (rev 45+ kayitlari: gold_kill / gold_assist / sup_sent; eski kayitlarda alanlar yok) ----
$gRuns = @($runs | Where-Object { $null -ne $_.gold_kill })
P "## Altın ve asist"
P ""
if ($gRuns.Count -eq 0) { P "(Altın/asist kaydı olan koşu yok.)" } else {
	P "Altın = yaratık öldürme altını (yere düşmez, anında verilir). Asist = çok oyunculuda öldürmeden önceki 8 sn içinde hasar/destek verip aldığın pay (hasar / destek / ikisi). Takım payı (rev 75+) = öldürme altınının %20'sinin yakındaki canlı oyunculara eşit bölünmesi ("team"; başka asist payıyla birleşirse asist sayılır). Destek gönderilen = arkadaşa can/kalkan/buff bildirimi sayısı."
	P ""
	P "| Karakter | Koşu (takım>1) | Ort. kill altını | Ort. asist sayısı | Ort. asist altını | Asist payı % | Takım payı altını | Hasar/Destek/İkisi (adet) | Destek gönderilen/dk |"
	P "|---|---|---|---|---|---|---|---|---|"
	foreach ($g in ($gRuns | Group-Object char_name | Sort-Object Name)) {
		$rs = @($g.Group)
		$mp = @($rs | Where-Object { [int]$_.team -gt 1 })
		$killG = Avg ($rs | ForEach-Object { [double]$_.gold_kill[1] })
		$aN = 0.0; $aG = 0.0; $nd = 0; $ns = 0; $nb = 0; $tG = 0.0
		foreach ($r in $mp) {
			foreach ($p in (Props $r.gold_assist)) {
				if ($p.Name -eq "team") { $tG += [double]$p.Value[1]; continue }
				$aN += [double]$p.Value[0]; $aG += [double]$p.Value[1]
				if ($p.Name -eq "dmg") { $nd += [int]$p.Value[0] } elseif ($p.Name -eq "sup") { $ns += [int]$p.Value[0] } else { $nb += [int]$p.Value[0] }
			}
		}
		$n = [math]::Max(1, $mp.Count)
		$mpKill = if ($mp.Count -gt 0) { Avg ($mp | ForEach-Object { [double]$_.gold_kill[1] }) } else { 0.0 }
		$share = if ($mp.Count -gt 0 -and ($aG / $n + $mpKill) -gt 0) { 100.0 * ($aG / $n) / ($aG / $n + $mpKill) } else { 0.0 }
		$supRate = if ($mp.Count -gt 0) { Avg ($mp | ForEach-Object { [double]$_.sup_sent / [math]::Max(1.0, [double]$_.time / 60.0) }) } else { 0.0 }
		P ("| {0} | {1} ({2}) | {3} | {4} | {5} | {6} | {7} | {8}/{9}/{10} | {11} |" -f $g.Name, $rs.Count, $mp.Count, (F1 $killG), (F1 ($aN / $n)), (F1 ($aG / $n)), (F1 $share), (F1 ($tG / $n)), $nd, $ns, $nb, (F1 $supRate))
	}
}
P ""

# ---- Sonsuz mod katlari (rev 61+: layers; eski kayitlarda alan yok) ----
# layers[kat] = [kosu sn, oldurme, takim seviyesi, verilen hasar, alinan hasar, saldiri gucu, azami can, saldiri hizi %, esya sayisi] - katin BASINDAKI toplamlar.
$lRuns = @($runs | Where-Object { $_.layers -and (Props $_.layers).Count -gt 0 })
P "## Sonsuz mod katları"
P ""
if ($lRuns.Count -eq 0) { P "(Kat kırılımı kayıtlı koşu yok: sonsuz moda girilmedi ya da kayıt eski sürümden.)" } else {
	P "Satır = o katın başındaki toplamlar; oranlar bir sonraki satırla farktan (son kat için koşu sonu toplamı) hesaplanır. Öldürme/sn doğuş hızına (~5/sn) yakınsa fazla hasar boşa gider (overkill)."
	P ""
	foreach ($r in $lRuns) {
		$rows = @(Props $r.layers | Sort-Object { [int]$_.Name })
		P ("### {0} ({1}) - {2} dk, koşu sonu seviye {3}" -f $r.char_name, $r.player, (F1 ([double]$r.time / 60.0)), $r.level)
		P ""
		P "| Kat | Başlangıç (dk) | Hasar/sn | Alınan/sn | Öldürme/sn | Seviye | Saldırı gücü | Azami can | Silah hızı % | Eşya |"
		P "|---|---|---|---|---|---|---|---|---|---|"
		for ($i = 0; $i -lt $rows.Count; $i++) {
			$v = $rows[$i].Value
			if ($i + 1 -lt $rows.Count) { $n = $rows[$i + 1].Value; $tN = [double]$n[0]; $kN = [double]$n[1]; $dN = [double]$n[3]; $aN = [double]$n[4] }
			else { $tN = [double]$r.time; $kN = [double]$r.kills; $dN = [double]$r.dealt; $aN = [double]$r.taken }
			$dt = [math]::Max(1.0, $tN - [double]$v[0])
			P ("| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} |" -f $rows[$i].Name, (F1 ([double]$v[0] / 60.0)), (F1 (([double]$dN - [double]$v[3]) / $dt)), (F1 (([double]$aN - [double]$v[4]) / $dt)), (F2 (($kN - [double]$v[1]) / $dt)), $v[2], (F1 $v[5]), (F1 $v[6]), (F1 $v[7]), $v[8])
		}
		P ""
	}
}
P ""

# ---- Bitis statlari + kart secimleri (rev 61+: stats / cards; eski kayitlarda alan yok) ----
$sRuns = @($runs | Where-Object { $_.stats -and (Props $_.stats).Count -gt 0 })
P "## Bitiş statları"
P ""
if ($sRuns.Count -eq 0) { P "(Bitiş statı kayıtlı koşu yok.)" } else {
	P "Kart + eşya + seviye dahil son değerler. Kritik şansı/hasarı yalnız kart payı. XP bonusu: ham → etkin (üst sınır +%100)."
	P ""
	P "| Karakter | Süre (dk) | Seviye | Saldırı gücü | Silah hızı % (aşan) | Kritik şansı / hasarı | Azami can | Yenilenme | Kalkan | Sıyrılma | XP bonusu ham→etkin | Şans | Eşya |"
	P "|---|---|---|---|---|---|---|---|---|---|---|---|---|"
	foreach ($r in ($sRuns | Sort-Object { [double]$_.time } -Descending)) {
		$s = $r.stats
		P ("| {0} | {1} | {2} | {3} | {4} ({5}) | {6} / {7} | {8} | {9} | {10} | {11} | {12}→{13} | {14} | {15} |" -f $r.char_name, (F1 ([double]$r.time / 60.0)), $r.level, (F1 $s.ap), (F1 $s.atk), (F1 $s.atk_over), (F2 $s.crit_c), (F2 $s.crit_d), (F1 $s.hp), (F1 $s.regen), (F1 $s.shield), (F2 $s.dodge), (F2 $s.exp), (F2 $s.exp_eff), (F1 $s.luck), @($r.items).Count)
	}
}
P ""
$cRuns = @($runs | Where-Object { $_.cards -and (Props $_.cards).Count -gt 0 })
P "## Seviye kartı seçimleri"
P ""
if ($cRuns.Count -eq 0) { P "(Kart kaydı olan koşu yok.)" } else {
	P "Toplam = tüm koşularda seçilen kart sayısı; K1..K4 = kart kademesi dağılımı. Koşu başına = toplam / koşu sayısı."
	P ""
	$cAgg = @{}
	foreach ($r in $cRuns) { foreach ($p in (Props $r.cards)) { if (-not $cAgg.ContainsKey($p.Name)) { $cAgg[$p.Name] = @(0, 0, 0, 0) }; for ($t = 0; $t -lt 4; $t++) { $cAgg[$p.Name][$t] += [int]$p.Value[$t] } } }
	P "| Kart | Toplam | Koşu başına | K1 | K2 | K3 | K4 |"
	P "|---|---|---|---|---|---|---|"
	foreach ($k in ($cAgg.Keys | Sort-Object { ($cAgg[$_] | Measure-Object -Sum).Sum } -Descending)) {
		$a = $cAgg[$k]; $sum = ($a | Measure-Object -Sum).Sum
		P ("| {0} | {1} | {2} | {3} | {4} | {5} | {6} |" -f $k, $sum, (F1 ($sum / [double]$cRuns.Count)), $a[0], $a[1], $a[2], $a[3])
	}
}
P ""

# ---- Haritalar ve bosslar (madde 597, docs/harita_icerik/PLAN.md bolum 5b kalibrasyon) ----
P "## Haritalar"
P ""
$mapRuns = @($runs | Where-Object { $_.map })
if ($mapRuns.Count -eq 0) {
	P "(Harita kimligi olan koşu yok: kayit alani BALANCE_REV 151'den sonra eklendi.)"
} else {
	P "K5 / K10 = o kademeye ulasan koşu orani; Zafer = zaferle biten koşu orani. Hedefler (PLAN 5b): K5 >= %60, K10 ~%30-40, zafer ~%15-25."
	P ""
	P "| Harita | Koşu | K5'e ulasan | K10'a ulasan | Zafer | Ort. sure (dk) |"
	P "|---|---|---|---|---|---|"
	foreach ($g in ($mapRuns | Group-Object map)) {
		$rs = @($g.Group); $n = $rs.Count
		$k5 = @($rs | Where-Object { [int]$_.tier -ge 5 }).Count
		$k10 = @($rs | Where-Object { [int]$_.tier -ge 10 }).Count
		$zf = @($rs | Where-Object { $_.victory }).Count
		P ("| {0} | {1} | {2} (%{3}) | {4} (%{5}) | {6} (%{7}) | {8} |" -f $g.Name, $n, $k5, [math]::Round(100.0 * $k5 / $n), $k10, [math]::Round(100.0 * $k10 / $n), $zf, [math]::Round(100.0 * $zf / $n), (F1 ((Avg ($rs | ForEach-Object { [double]$_.time })) / 60.0)))
	}
}
P ""
P "## Bosslar"
P ""
$bRuns = @($runs | Where-Object { $_.boss_fights -and (Props $_.boss_fights).Count -gt 0 })
if ($bRuns.Count -eq 0) {
	P "(Boss dovusu kaydi olan koşu yok.)"
} else {
	P "Deneme = bir boss doguşu. Medyan sure = oldurulen dovuslerin doguştan olume saniyesi. Olumle biten = boss yasarken koşunun KAYBEDILMESI (hedef: K5 en cok ~%25). Coklu oyuncuda her oyuncunun kaydi ayri sayilir."
	P ""
	P "| Boss | Deneme | Oldurulen | Medyan sure (sn) | Olumle biten | Takim boyu (ort.) |"
	P "|---|---|---|---|---|---|"
	$bAgg = @{}
	foreach ($r in $bRuns) {
		foreach ($p in (Props $r.boss_fights)) {
			if (-not $bAgg.ContainsKey($p.Name)) { $bAgg[$p.Name] = New-Object System.Collections.Generic.List[object] }
			$vals = @($p.Value)
			if ($vals.Count -gt 0 -and -not ($vals[0] -is [System.Array])) { $vals = @(,$vals) } ## tek satirlik kayit duzlesmis gelirse sar
			foreach ($row in $vals) { $bAgg[$p.Name].Add([pscustomobject]@{ Spawn = [double]$row[0]; Death = [double]$row[1]; Team = [double]$row[2]; Lost = ([string]$r.end_reason -eq "lost") }) }
		}
	}
	foreach ($k in ($bAgg.Keys | Sort-Object)) {
		$rows = $bAgg[$k].ToArray(); $killed = @($rows | Where-Object { $_.Death -ge 0 }); $lost = @($rows | Where-Object { $_.Death -lt 0 -and $_.Lost })
		$med = if ($killed.Count -gt 0) { F1 (Med ($killed | ForEach-Object { $_.Death - $_.Spawn })) } else { "-" }
		P ("| {0} | {1} | {2} | {3} | {4} (%{5}) | {6} |" -f $k, $rows.Count, $killed.Count, $med, $lost.Count, [math]::Round(100.0 * $lost.Count / [math]::Max(1, $rows.Count)), (F1 (Avg ($rows | ForEach-Object { $_.Team }))))
	}
}
P ""

# ---- Ozet uyarilar ----
$head = New-Object System.Collections.Generic.List[string]
$head.Add("## Öne çıkanlar")
$head.Add("")
if ($flags.Count -eq 0) { $head.Add("- Esik asan bir sey yok (ya da veri az).") } else { foreach ($f in $flags) { $head.Add("- $f") } }
$head.Add("")
$idx = 4
$o.InsertRange($idx, $head)

New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
$o | Out-File -FilePath $Out -Encoding utf8
Write-Host "Rapor yazildi: $Out ($($runs.Count) koşu, $($flags.Count) uyari)"
