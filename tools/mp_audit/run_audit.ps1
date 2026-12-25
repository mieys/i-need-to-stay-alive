# Çok oyunculu senkron denetimi - iki GERÇEK süreç (host + istemci, başsız LAN). Kullanım:
#   powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 [-Mode sync|rejoin|security|migration|revive|dog|minotaur|underground|bosscatchup|bond|lobby|newfx|cadi|mana|melek|paladin|oakley|sarjor|gokkusagi|ev|zindan|limbo|gorev|evcil|vampir|teslim|shamanaura|anahtar|haritaoy|ruhyolu|freya|damian|damianr|lyra|lyra_el|lyra_q|hadime|morgana|felix|kale|kamp|tekyol|arashi|pixie|ninja|bram|bramperf|kaya|gemi|talonr|dugum|buz|mincika|katana|hucum|zaman|hikaye|hikayeson|civi|yayarcane|les|kahraman] [-Secs 40] [-N 70]
# Çıktı: %TEMP%\lilslayers_mp_audit\<mod>\{host,client}.json + özet. Karşılaştırma: python tools/mp_audit/sync_audit_compare.py <klasör> (sync modu).
#   sync   : host = Assasin, istemci = Vampir; yaratıklar + yetenekler + dükkan alımı; her 1 sn'de gerçek durum vs diğer tarafın kuklası, yaratık/drop sayıları,
#            ENet trafiği. rejoin : istemci 12. sn'de düşer, 2 sn sonra aynı kimlikle geri katılır; yakalama (yaratık/drop/silah/seviye) karşılaştırılır.
param([string]$Mode = "sync", [int]$Secs = 40, [int]$N = 70, [int]$Port = 7797, [int]$TimeoutSec = 240, [string]$Net = "lan", [string]$Kill = "crash")
$godot = "C:\Users\perva\Desktop\Ar$([char]0x015F)iv\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = Join-Path $env:USERPROFILE ".ziva\engines\godot\4.7.2\Godot.exe" }
$proj = (Resolve-Path "$PSScriptRoot\..\..").Path
$dir = Join-Path $env:TEMP "lilslayers_mp_audit\$Mode$Net"
New-Item -ItemType Directory -Force $dir | Out-Null
Remove-Item (Join-Path $dir "*") -Force -ErrorAction SilentlyContinue
$runner = if ($Mode -eq "yildiz") { "res://tools/mp_audit/yildiz_audit.gd" } elseif ($Mode -eq "lyra_q") { "res://tools/mp_audit/lyra_q_audit.gd" } elseif ($Mode -eq "rejoin") { "res://tools/mp_audit/rejoin_audit.gd" } elseif ($Mode -eq "security") { "res://tools/mp_audit/security_audit.gd" } elseif ($Mode -eq "migration") { "res://tools/mp_audit/migration_audit.gd" } elseif ($Mode -eq "revive") { "res://tools/mp_audit/revive_audit.gd" } elseif ($Mode -eq "dog") { "res://tools/mp_audit/dog_audit.gd" } elseif ($Mode -eq "minotaur") { "res://tools/mp_audit/minotaur_audit.gd" } elseif ($Mode -eq "underground") { "res://tools/mp_audit/underground_audit.gd" } elseif ($Mode -eq "bosscatchup") { "res://tools/mp_audit/boss_catchup_audit.gd" } elseif ($Mode -eq "bond") { "res://tools/mp_audit/bond_audit.gd" } elseif ($Mode -eq "lobby") { "res://tools/mp_audit/lobby_audit.gd" } elseif ($Mode -eq "kahraman") { "res://tools/mp_audit/kahraman_audit.gd" } elseif ($Mode -eq "newfx") { "res://tools/mp_audit/newfx_audit.gd" } elseif ($Mode -eq "cadi") { "res://tools/mp_audit/cadi_audit.gd" } elseif ($Mode -eq "mana") { "res://tools/mp_audit/mana_audit.gd" } elseif ($Mode -eq "melek") { "res://tools/mp_audit/melek_audit.gd" } elseif ($Mode -eq "paladin") { "res://tools/mp_audit/paladin_audit.gd" } elseif ($Mode -eq "oakley") { "res://tools/mp_audit/oakley_audit.gd" } elseif ($Mode -eq "sarjor") { "res://tools/mp_audit/sarjor_audit.gd" } elseif ($Mode -eq "les") { "res://tools/mp_audit/les_audit.gd" } elseif ($Mode -eq "civi") { "res://tools/mp_audit/civi_audit.gd" } elseif ($Mode -eq "yayarcane") { "res://tools/mp_audit/yay_arcane_audit.gd" } elseif ($Mode -eq "gokkusagi") { "res://tools/mp_audit/gokkusagi_audit.gd" } elseif ($Mode -eq "ev") { "res://tools/mp_audit/ev_audit.gd" } elseif ($Mode -eq "zindan") { "res://tools/mp_audit/zindan_audit.gd" } elseif ($Mode -eq "limbo") { "res://tools/mp_audit/limbo_audit.gd" } elseif ($Mode -eq "gorev") { "res://tools/mp_audit/gorev_audit.gd" } elseif ($Mode -eq "evcil") { "res://tools/mp_audit/evcil_audit.gd" } elseif ($Mode -eq "vampir") { "res://tools/mp_audit/vampir_audit.gd" } elseif ($Mode -eq "teslim") { "res://tools/mp_audit/teslim_audit.gd" } elseif ($Mode -eq "shamanaura") { "res://tools/mp_audit/shaman_aura_audit.gd" } elseif ($Mode -eq "talonr") { "res://tools/mp_audit/talon_r_audit.gd" } elseif ($Mode -eq "hucum") { "res://tools/mp_audit/hucum_audit.gd" } elseif ($Mode -eq "zaman") { "res://tools/mp_audit/zaman_audit.gd" } elseif ($Mode -eq "buz") { "res://tools/mp_audit/buz_audit.gd" } elseif ($Mode -eq "mincika") { "res://tools/mp_audit/mincika_audit.gd" } elseif ($Mode -eq "katana") { "res://tools/mp_audit/katana_audit.gd" } elseif ($Mode -eq "cakram") { "res://tools/mp_audit/cakram_audit.gd" } elseif ($Mode -eq "anahtar") { "res://tools/mp_audit/anahtar_audit.gd" } elseif ($Mode -eq "freya") { "res://tools/mp_audit/freya_audit.gd" } elseif ($Mode -eq "damian") { "res://tools/mp_audit/damian_audit.gd" } elseif ($Mode -eq "damianr") { "res://tools/mp_audit/damian_r_audit.gd" } elseif ($Mode -eq "lyra") { "res://tools/mp_audit/lyra_audit.gd" } elseif ($Mode -eq "lyra_el") { "res://tools/mp_audit/lyra_el_audit.gd" } elseif ($Mode -eq "kale") { "res://tools/mp_audit/kale_audit.gd" } elseif ($Mode -eq "kamp") { "res://tools/mp_audit/kamp_audit.gd" } elseif ($Mode -eq "tekyol") { "res://tools/mp_audit/tek_yol_audit.gd" } elseif ($Mode -eq "kanama") { "res://tools/mp_audit/kanama_audit.gd" } elseif ($Mode -eq "hadime") { "res://tools/mp_audit/hadime_audit.gd" } elseif ($Mode -eq "morgana") { "res://tools/mp_audit/morgana_audit.gd" } elseif ($Mode -eq "bram") { "res://tools/mp_audit/bram_audit.gd" } elseif ($Mode -eq "bramperf") { "res://tools/mp_audit/bram_perf_audit.gd" } elseif ($Mode -eq "arashi") { "res://tools/mp_audit/arashi_audit.gd" } elseif ($Mode -eq "ninja") { "res://tools/mp_audit/ninja_audit.gd" } elseif ($Mode -eq "pixie") { "res://tools/mp_audit/pixie_audit.gd" } elseif ($Mode -eq "kaya") { "res://tools/mp_audit/kaya_audit.gd" } elseif ($Mode -eq "gemi") { "res://tools/mp_audit/gemi_audit.gd" } elseif ($Mode -eq "dugum") { "res://tools/mp_audit/dugum_audit.gd" } elseif ($Mode -eq "felix") { "res://tools/mp_audit/felix_audit.gd" } elseif ($Mode -eq "ruhyolu") { "res://tools/mp_audit/ruh_yolu_audit.gd" } elseif ($Mode -like "hikaye*") { "res://tools/mp_audit/hikaye_audit.gd" } elseif ($Mode -eq "haritaoy") { "res://tools/mp_audit/harita_oy_audit.gd" } else { "res://tools/mp_audit/sync_audit.gd" }
$env:LILSLAYERS_UNLOCK_ALL = "1"; ## Ruh Mağazası kilitleri (madde 121) denetimdeki silah/karakter alımlarını engellemesin
$env:MP_NET = $Net; $env:MP_TAG = "MPA" + (Get-Random -Maximum 99999); $env:MP_DIR = $dir; $env:MP_PORT = "$Port"; $env:MP_SECS = "$Secs"; $env:MP_N = "$N"
$args0 = @("--headless", "--path", "`"$proj`"")
$env:MP_HIKAYE = $(if ($Mode -eq "hikayeson") { "son" } else { "oy" })
$env:MP_KILL = $Kill
$env:MP_ROLE = "host"; $env:LILSLAYERS_UID = "uidhost0001"
$h = Start-Process -FilePath $godot -ArgumentList ($args0 + @("--log-file", "`"$dir\host.log`"", "-s", $runner)) -NoNewWindow -PassThru -RedirectStandardOutput "$dir\host_out.txt" -RedirectStandardError "$dir\host_err.txt"
Start-Sleep -Milliseconds 1500
$env:MP_KILL = $Kill
$env:MP_ROLE = $(if ($Mode -eq "migration") { "b" } else { "client" }); $env:LILSLAYERS_UID = "uidclient0002"
$c = Start-Process -FilePath $godot -ArgumentList ($args0 + @("--log-file", "`"$dir\client.log`"", "-s", $runner)) -NoNewWindow -PassThru -RedirectStandardOutput "$dir\client_out.txt" -RedirectStandardError "$dir\client_err.txt"
$procs = @($h, $c)
$roles = @("host", $(if ($Mode -eq "migration") { "b" } else { "client" }))
if ($Mode -eq "migration") {
	## 3. süreç: ikinci istemci "c" (host düşünce yeni host'a bağlanan). Yeni host "b" olur (ilk katılan).
	$env:MP_ROLE = "c"; $env:LILSLAYERS_UID = "uidclient0003"
	$c2 = Start-Process -FilePath $godot -ArgumentList ($args0 + @("--log-file", "`"$dir\c.log`"", "-s", $runner)) -NoNewWindow -PassThru -RedirectStandardOutput "$dir\c_out.txt" -RedirectStandardError "$dir\c_err.txt"
	$procs += $c2; $roles += "c"
}
if ($Mode -eq "security" -or $Mode -eq "lobby" -or $Mode -eq "kahraman") {
	## 3. süreç: oyun BAŞLADIKTAN sonra bağlanan yabancı (kendi bayrak dosyasını bekler, bkz. security_audit.gd)
	$env:MP_ROLE = "stranger"; $env:LILSLAYERS_UID = "uidstranger03"
	$st = Start-Process -FilePath $godot -ArgumentList ($args0 + @("--log-file", "`"$dir\stranger.log`"", "-s", $runner)) -NoNewWindow -PassThru -RedirectStandardOutput "$dir\stranger_out.txt" -RedirectStandardError "$dir\stranger_err.txt"
	$procs += $st; $roles += "stranger"
}
foreach ($p in $procs) { if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); Write-Output "RUN: zaman asimi" } }
foreach ($r in $roles) {
	Get-Content "$dir\$($r)_out.txt", "$dir\$($r)_err.txt" -Encoding UTF8 -ErrorAction SilentlyContinue |
		Select-String -Pattern "^MP|SCRIPT ERROR|ERROR:|Invalid|Nonexistent|Assertion|Parse Error" | Where-Object { $_.Line -notmatch "invalid UID|resources still in use|ObjectDB" } |
		ForEach-Object { "[$r] $($_.Line)" } | Select-Object -First 25
}
"Çıktı klasörü: $dir"
