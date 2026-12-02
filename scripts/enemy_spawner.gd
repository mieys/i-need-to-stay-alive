extends Node2D

## Yaratıkların duvar dolanma yol ızgarası (bkz. _ready / enemy_pathing.gd).
const EnemyPathingScript: GDScript = preload("res://scripts/enemy_pathing.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const BaseZonesScript := preload("res://scripts/pvp/base_zones.gd") ## PvPvE takım üssü (madde 607)
const GameModeScript := preload("res://scripts/pvp/game_mode.gd") ## 2v2 PvP: zafer = K10 bossunun son vuruşunu yapan takım, zorluk iki takımın yüksek seviyesine bakar (madde 617)
const PvpNetScript := preload("res://scripts/pvp/pvp_net.gd")
const BASE_SPAWN_MARGIN := 300.0 ## doğuş noktası üs yarıçapı + bu kadar içine düşmez (team_bases.gd SPAWN_MARGIN)
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd") ## boss dövüş süresi kaydı (madde 597)

## Full 15-Kademe (+ Final Kademe) creature roster, built from
## visuals/yaratıklar/. Every id here matches scenes/creatures/enemy_<id>.tscn.
const SCENES := {
	"rat1": preload("res://scenes/creatures/enemy_rat1.tscn"),
	"rat2": preload("res://scenes/creatures/enemy_rat2.tscn"),
	"rat3": preload("res://scenes/creatures/enemy_rat3.tscn"),
	"slime1": preload("res://scenes/creatures/enemy_slime1.tscn"),
	"slime2": preload("res://scenes/creatures/enemy_slime2.tscn"),
	"slime3": preload("res://scenes/creatures/enemy_slime3.tscn"),
	"slime4": preload("res://scenes/creatures/enemy_slime4.tscn"),
	"slime5": preload("res://scenes/creatures/enemy_slime5.tscn"),
	"slime6": preload("res://scenes/creatures/enemy_slime6.tscn"),
	"slime7": preload("res://scenes/creatures/enemy_slime7.tscn"),
	"iskelet1": preload("res://scenes/creatures/enemy_iskelet1.tscn"),
	"iskelet2": preload("res://scenes/creatures/enemy_iskelet2.tscn"),
	"iskelet3": preload("res://scenes/creatures/enemy_iskelet3.tscn"),
	"zombie1": preload("res://scenes/creatures/enemy_zombie1.tscn"),
	"zombie2": preload("res://scenes/creatures/enemy_zombie2.tscn"),
	"zombie3": preload("res://scenes/creatures/enemy_zombie3.tscn"),
	"lich1": preload("res://scenes/creatures/enemy_lich1.tscn"),
	"lich2": preload("res://scenes/creatures/enemy_lich2.tscn"),
	"lich3": preload("res://scenes/creatures/enemy_lich3.tscn"),
	"ork1": preload("res://scenes/creatures/enemy_ork1.tscn"),
	"ork2": preload("res://scenes/creatures/enemy_ork2.tscn"),
	"ork3": preload("res://scenes/creatures/enemy_ork3.tscn"),
	"agac1": preload("res://scenes/creatures/enemy_agac1.tscn"),
	"agac2": preload("res://scenes/creatures/enemy_agac2.tscn"),
	"agac3": preload("res://scenes/creatures/enemy_agac3.tscn"),
	"bitki1": preload("res://scenes/creatures/enemy_bitki1.tscn"),
	"bitki2": preload("res://scenes/creatures/enemy_bitki2.tscn"),
	"bitki3": preload("res://scenes/creatures/enemy_bitki3.tscn"),
	"golem1": preload("res://scenes/creatures/enemy_golem1.tscn"),
	"golem2": preload("res://scenes/creatures/enemy_golem2.tscn"),
	"golem3": preload("res://scenes/creatures/enemy_golem3.tscn"),
	"mantar1": preload("res://scenes/creatures/enemy_mantar1.tscn"),
	"mantar2": preload("res://scenes/creatures/enemy_mantar2.tscn"),
	"mantar3": preload("res://scenes/creatures/enemy_mantar3.tscn"),
	"demon1": preload("res://scenes/creatures/enemy_demon1.tscn"),
	"demon2": preload("res://scenes/creatures/enemy_demon2.tscn"),
	"demon3": preload("res://scenes/creatures/enemy_demon3.tscn"),
	"hayalet1": preload("res://scenes/creatures/enemy_hayalet1.tscn"),
	"hayalet2": preload("res://scenes/creatures/enemy_hayalet2.tscn"),
	"hayalet3": preload("res://scenes/creatures/enemy_hayalet3.tscn"),
	"rontgen1": preload("res://scenes/creatures/enemy_rontgen1.tscn"),
	"rontgen2": preload("res://scenes/creatures/enemy_rontgen2.tscn"),
	"rontgen3": preload("res://scenes/creatures/enemy_rontgen3.tscn"),
	"vampire1": preload("res://scenes/creatures/enemy_vampire1.tscn"),
	"vampire2": preload("res://scenes/creatures/enemy_vampire2.tscn"),
	"vampire3": preload("res://scenes/creatures/enemy_vampire3.tscn"),
	"iblis1": preload("res://scenes/creatures/enemy_iblis1.tscn"),
	"iblis2": preload("res://scenes/creatures/enemy_iblis2.tscn"),
	"iblis3": preload("res://scenes/creatures/enemy_iblis3.tscn"),
	"minotaur1": preload("res://scenes/creatures/enemy_minotaur1.tscn"), ## Ana harita Kademe 5 bossu (bkz. NEW_BOSS_TIERS)
	"underground1": preload("res://scenes/creatures/enemy_underground1.tscn"), ## Kademe 5 bossu: Yeraltı Canavarı (görünmez havuz)
	"sandworm1": preload("res://scenes/creatures/enemy_sandworm1.tscn"), ## Yeraltı Canavarı'nın solucan uzvu (bkz. LIMB_IDS)
	"balkabagi1": preload("res://scenes/creatures/enemy_balkabagi1.tscn"), ## Balkabağı Kafa bossu (Bataklık haritası K5, Aşama 3; ana haritada doğmaz)
	"wendigo1": preload("res://scenes/creatures/enemy_wendigo1.tscn"), ## Wendigo: ana harita Kademe 10 (SON) bossu (bkz. NEW_BOSS_TIERS)
	"banshee1": preload("res://scenes/creatures/enemy_banshee1.tscn"), ## Banshee: gece bossu (bkz. NIGHT_BOSS_IDS), Bataklık haritası K10 bossu (Aşama 3)
	"ucansetan1": preload("res://scenes/creatures/enemy_ucansetan1.tscn"), ## Uçan Şeytan: Altın Kumlar haritası K10 bossu (Aşama 3)
	"kabak1": preload("res://scenes/creatures/enemy_kabak1.tscn"), ## Balkabağı Kafa'nın patlayan balkabağı minyonu (bkz. SUMMON_STATS)
	"yarasa1": preload("res://scenes/creatures/enemy_yarasa1.tscn"), ## Balkabağı Kafa'nın kanatan yarasası (bkz. SUMMON_STATS)
	"gonca1": preload("res://scenes/creatures/enemy_gonca1.tscn"), ## Zehirli Gonca: Kara Bataklık K5 bossu (madde 682, gonca_boss.gd)
	"filiz1": preload("res://scenes/creatures/enemy_filiz1.tscn"), ## Zehirli Gonca'nın tohumdan çıkan yavrusu (bkz. SUMMON_STATS, gonca_filiz.gd)
	"medusa1": preload("res://scenes/creatures/enemy_medusa1.tscn"), ## Medusa: Altın Kumlar K10 (son) bossu (madde 682, medusa_boss.gd)
	## ÜÇ KARDEŞ (2026-11-14): ana haritanın K10 (son) bossu, üçü tek boss (kardes_boss.gd; ortak 3 parçalı bar boss_bar_top.gd)
	"kardes_kilic1": preload("res://scenes/creatures/enemy_kardes_kilic1.tscn"),
	"kardes_ok1": preload("res://scenes/creatures/enemy_kardes_ok1.tscn"),
	"kardes_buyu1": preload("res://scenes/creatures/enemy_kardes_buyu1.tscn"),
	## YENİ HAVUZ (madde 575, 2026-11-11, kullanıcı: "4 yaratık, her birinin 3 kademesi ... spawnlama olayını henüz ayarlama"): TIER_ROSTER/ELITE_BY_TIER'da YOK,
	## yalnız debug menüsünden doğar. Yetenekler enemy_abilities.gd (goblin/gnoll/kertenkele/pelte: 1. kademe düz, 2-3 kendi yeteneği).
	"goblin1": preload("res://scenes/creatures/enemy_goblin1.tscn"),
	"goblin2": preload("res://scenes/creatures/enemy_goblin2.tscn"), ## Mızrak Hamlesi (atılış)
	"goblin3": preload("res://scenes/creatures/enemy_goblin3.tscn"), ## Mızrak Fırlatma
	"gnoll1": preload("res://scenes/creatures/enemy_gnoll1.tscn"),
	"gnoll2": preload("res://scenes/creatures/enemy_gnoll2.tscn"), ## Yırtıcı Sıçrayış
	"gnoll3": preload("res://scenes/creatures/enemy_gnoll3.tscn"), ## Kan Uluması (sürüyü öfkelendirir)
	"kertenkele1": preload("res://scenes/creatures/enemy_kertenkele1.tscn"),
	"kertenkele2": preload("res://scenes/creatures/enemy_kertenkele2.tscn"), ## Zehir Tükürüğü
	"kertenkele3": preload("res://scenes/creatures/enemy_kertenkele3.tscn"), ## Tırpan Kasırgası
	"pelte1": preload("res://scenes/creatures/enemy_pelte1.tscn"), ## Bomba Pelte: fitil + kendini patlatır
	"pelte2": preload("res://scenes/creatures/enemy_pelte2.tscn"), ## Ateş Pelte: Alev Halkası
	"pelte3": preload("res://scenes/creatures/enemy_pelte3.tscn"), ## Kristal Pelte: Kristal Saçması
}

## hp/dmg multiplier per family, used only to compute a fresh, tier-appropriate
## stat block for Boss Kademe / Final Kademe spawns (see _spawn_boss_group) -
## completely independent of whatever regular-tier stats that same id's scene
## normally carries (enemy.gd's apply_boss_stats() overrides them outright).
const FAMILY_MULT := {
	"rat": {"hp": 0.5, "dmg": 0.6}, "slime": {"hp": 0.7, "dmg": 0.7},
	"iskelet": {"hp": 1.0, "dmg": 1.0}, "zombie": {"hp": 1.3, "dmg": 1.1},
	"ork": {"hp": 1.25, "dmg": 1.3}, "lich": {"hp": 1.1, "dmg": 1.1},
	"agac": {"hp": 1.8, "dmg": 1.4}, "bitki": {"hp": 1.2, "dmg": 1.0},
	"golem": {"hp": 2.3, "dmg": 1.6}, "mantar": {"hp": 1.3, "dmg": 1.1},
	"demon": {"hp": 1.6, "dmg": 1.3}, "hayalet": {"hp": 0.85, "dmg": 1.1},
	"rontgen": {"hp": 1.15, "dmg": 1.2}, "vampire": {"hp": 1.15, "dmg": 1.25},
	"iblis": {"hp": 0.8, "dmg": 1.0},
	"goblin": {"hp": 0.75, "dmg": 0.9}, "gnoll": {"hp": 1.15, "dmg": 1.2},
	"kertenkele": {"hp": 1.3, "dmg": 1.25}, "pelte": {"hp": 0.8, "dmg": 0.9},
	"filiz": {"hp": 1.2, "dmg": 1.0},
}

## Which family each id belongs to (for the FAMILY_MULT lookup above).
const ID_FAMILY := {
	"rat1": "rat", "rat2": "rat", "rat3": "rat",
	"slime1": "slime", "slime2": "slime", "slime3": "slime", "slime4": "slime",
	"slime5": "slime", "slime6": "slime", "slime7": "slime",
	"iskelet1": "iskelet", "iskelet2": "iskelet", "iskelet3": "iskelet",
	"zombie1": "zombie", "zombie2": "zombie", "zombie3": "zombie",
	"lich1": "lich", "lich2": "lich", "lich3": "lich",
	"ork1": "ork", "ork2": "ork", "ork3": "ork",
	"agac1": "agac", "agac2": "agac", "agac3": "agac",
	"bitki1": "bitki", "bitki2": "bitki", "bitki3": "bitki",
	"golem1": "golem", "golem2": "golem", "golem3": "golem",
	"mantar1": "mantar", "mantar2": "mantar", "mantar3": "mantar",
	"demon1": "demon", "demon2": "demon", "demon3": "demon",
	"hayalet1": "hayalet", "hayalet2": "hayalet", "hayalet3": "hayalet",
	"rontgen1": "rontgen", "rontgen2": "rontgen", "rontgen3": "rontgen",
	"vampire1": "vampire", "vampire2": "vampire", "vampire3": "vampire",
	"iblis1": "iblis", "iblis2": "iblis", "iblis3": "iblis",
	"minotaur1": "minotaur",
	"underground1": "underground", "sandworm1": "sandworm",
	"goblin1": "goblin", "goblin2": "goblin", "goblin3": "goblin",
	"gnoll1": "gnoll", "gnoll2": "gnoll", "gnoll3": "gnoll",
	"kertenkele1": "kertenkele", "kertenkele2": "kertenkele", "kertenkele3": "kertenkele",
	"pelte1": "pelte", "pelte2": "pelte", "pelte3": "pelte",
	"balkabagi1": "balkabagi", "kabak1": "kabak", "yarasa1": "yarasa", "wendigo1": "wendigo", "banshee1": "banshee", "ucansetan1": "ucansetan",
	"gonca1": "gonca", "filiz1": "filiz", "medusa1": "medusa", ## madde 682
	"kardes_kilic1": "kardes_kilic", "kardes_ok1": "kardes_ok", "kardes_buyu1": "kardes_buyu", ## Üç Kardeş
}

## HARİTA İÇERİĞİ (madde 597, docs/harita_icerik/PLAN.md, 2026-11-11): oyun TÜM haritalarda 10 kademe. Kademe 5'te 1. boss, Kademe 10'da 2. (SON) boss;
## 2. boss ölünce zafer. Ayrı "Final kademesi" (16) yok; 11+ yalnız sonsuz modun ölçek kademeleridir (EndlessMath.BASE_TIER = LAST_TIER).
## "15" varsayımı olan her yer bu sabite bağlıdır (grep: LAST_TIER).
const LAST_TIER := 10

## Regular spawn roster per Kademe (1-LAST_TIER) - NOT cumulative: only the current
## tier's own list spawns as "trash" enemies. Seçim eşit olasılıklı, tekrar = ağırlık.
## ANA HARİTA (madde 597): K1-8 bugünkü tablo, K9 = eski K10 (orman yaratıkları), K10 = eski K11-12 + 3. haller. Eski K9 slime sürüsü ve
## K13-15 (demon/hayalet/röntgen/vampir/iblis) ana haritadan çıktı (Aşama 2'de diğer haritaların havuzlarına girecek).
const TIER_ROSTER := {
	## Madde 368 (kullanıcı: "K1-K2'ye ikinci bir yaratık türü"): K1'e kemik atan İskelet eklendi; seçim eşit olasılıklı olduğundan slime iki kez yazıldı (~%67 slime / %33 iskelet).
	1: ["slime1", "slime1", "iskelet1"],
	2: ["slime1", "iskelet1"],
	3: ["slime1", "zombie1", "iskelet1", "iskelet2"],
	4: ["slime1", "zombie1", "zombie2", "iskelet2"],
	5: ["lich1", "zombie2", "zombie3", "iskelet1", "iskelet2"],
	6: ["ork1", "slime1", "zombie3", "iskelet2"],
	7: ["lich1", "lich2", "ork1", "ork2", "iskelet2"],
	8: ["lich2", "ork2", "ork3", "slime2", "iskelet3"],
	9: ["agac1", "bitki1", "golem1", "mantar1"],
	10: ["agac2", "bitki2", "bitki3", "golem2", "golem3", "mantar2", "mantar3"],
}

## Kullanıcı isteği (2026-09-27): "oyun başlangıcındaki kademe 1 slimelar 90 saniye sonra doğmaya başlasın" - oyunun ilk
## SLIME_START_DELAY saniyesinde (game_time) rosterdeki slime'lar çıkarılır (Kademe 1'de sadece fareler doğar). Normal
## doğma ve görev dalgası aynı yardımcıyı (_spawnable_roster) kullanır.
## 2026-10-17: fareler oyundan kalktı, slime'lar onların yerine geldi -> gecikme kapalı (0).
const SLIME_START_DELAY := 0.0


func _spawnable_roster(tier: int) -> Array:
	var roster: Array = TIER_ROSTER.get(tier, TIER_ROSTER.get(1, []))
	if GameManager.game_time >= SLIME_START_DELAY:
		return roster
	return roster.filter(func(id: String) -> bool: return not id.begins_with("slime"))


## KADEME BOSSLARI (madde 597): her haritada TAM 2 boss - Kademe 5'te 1. boss, Kademe 10'da (LAST_TIER) 2. ve SON boss. Boss, kademesinin
## süresinin boss_trigger_fraction'ında (%75) doğar; kademe saati o kademenin sonunda boss ölene kadar bekler (_tier_time). SON bossun
## ölümü ZAFERDİR (_check_victory; "Sonsuza Devam Et" -> sonsuz mod). Eski ayrı Final kademesi (16, 13 bosslu BOSS_TIERS/FINAL_CREATURES,
## GameManager.bosses_enabled yolu) KALDIRILDI. Kademe -> [yaratık kimlikleri]. Yeni boss geldikçe FIXED_BOSS_STATS'a statları, boss_bar_art.gd NAMES'e adı.
## Bu tablo ANA HARİTANIN bossları (ve kendi tablosu olmayan haritaların); diğer haritalar profillerindeki `bosslar` ile gelir (madde 682, bkz. boss_tiers_for_map).
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const NEW_BOSS_TIERS := {
	5: ["minotaur1"],
	10: ["kardes_kilic1", "kardes_ok1", "kardes_buyu1"], ## ÜÇ KARDEŞ (2026-11-14, kullanıcı: "ana haritanın en büyük bossu"; eski K10 Wendigo çıktı, dosyaları duruyor). Üçü ölünce zafer.
}

## Gece bossları (Banshee, 2026-10-09: "zifiri gece olduğunda doğar, var olduğu sürece asla gündüz olmaz"): bu KİMLİKLERDEN biri doğacaksa
## boss doğmadan önce atmosphere.gd gece kilidi istenir ve DERİN GECE olunca doğar (gündüzse saat hızla geceye akar, ~10 sn). Kilit, boss ölünce
## (ya da kalmayınca) kendiliğinden açılır. (Eskiden kademe numarasına bağlıydı [15]; haritaya göre kademe değiştiği için kimliğe bağlandı, madde 597.)
const NIGHT_BOSS_IDS := ["banshee1"]

## Elle belirlenmiş NİHAİ statlı bosslar (kullanıcı isteği 2026-10-08, Minotaur: "Canı 80.000, Kalkanı 90.000, Kalkan Soğurması %80, Hasarı 100",
## sonra aynı gün "Kalkanını ve canını %60 azalt" -> can 32.000, kalkan 36.000).
## boss_base_stats / FAMILY_MULT / global çarpan zinciri bu değerleri ÜRETMEZ: tablodaki sayılar tek oyunculuda AYNEN kullanılır (bkz.
## _apply_fixed_boss_stats). Çok oyunculuda can ve kalkan TÜM yaratıklarla aynı kuralla ekstra oyuncu başına +%50 büyür
## (EXTRA_PLAYER_DEFENSE_MULT); hasar büyümez. reward_ref: altın/XP ödülü bu kimlikli referans bossun (aynı Kademe) ödülüne EŞİT kalır -
## ödüller can sayısına bağlanmaz ("ödüller değişmez" ilkesi, bkz. _apply_global_buff).
const FIXED_BOSS_STATS := {
	"minotaur1": {"health": 11200.0, "shield": 12600.0, ## 2026-12-02: can/kalkan -%50 (22.400/25.200 -> 11.200/12.600); 2026-10-19: -%30 (32.000/36.000 -> 22.400/25.200)
	 "protection": 0.8, "damage": 100.0, "reward_ref": "iskelet3"},
	## Yeraltı Canavarı (2026-10-09, "Bossun canı 50.000 Kalkanı 60.000"; kalkan soğurması verilmedi -> standart boss %90; hasarlar uzuvlarda: asit 110, savurma 130, bkz. worm_boss_math.gd).
	## Bu havuz SADECE uzuvlar üzerinden azalır: toplam ~110.000 hasar (can + kalkan) = ~55 uzuv (worm_boss_math.gd LIMB_THRESHOLD 2.000).
	"underground1": {"health": 50000.0, "shield": 60000.0, "protection": 0.9, "damage": 0.0, "reward_ref": "iskelet3"},
	## Balkabağı Kafa (2026-10-09, Kademe 8): kullanıcı can/kalkan VERMEDİ (benim seçimim: 100.000 / 120.000, soğurma %85 - Minotaur 32k/36k ile Wendigo 200k/280k arası); "normal halinden 2 kat büyük" -> "scale" 2.0;
	## normal saldırı 20 (ateş topu 10, kabak patlaması 20, yarasa kanaması 5/sn pumpkin_boss.gd / pumpkin_minions.gd'de). reward_ref: Kademe 8 referans bossu (ork3).
	## 2026-10-10 (kullanıcı: "balkabağı bossunun boyutunu %30 küçült ... hasarını 2 kat arttır"): scale 2.0 -> 1.4, normal saldırı 20 -> 40 (ateş topu/kabak patlaması/yarasa x2: pumpkin_boss.gd/pumpkin_minions.gd/SUMMON_STATS).
	"balkabagi1": {"health": 100000.0, "shield": 120000.0, "protection": 0.85, "damage": 40.0, "reward_ref": "ork3", "scale": 1.4},
	## Wendigo (2026-10-09, Kademe 12, belgeden AYNEN): Can 200.000 Kalkan 280.000 Kalkan soğurması %85; normal saldırı 120 (sarmaşık 100 / kaya 130 wendigo_boss.gd'de); "normal halinden 3 kat büyük" -> scale 3.0.
	"wendigo1": {"health": 200000.0, "shield": 280000.0, "protection": 0.85, "damage": 120.0, "reward_ref": "agac3", "scale": 3.0},
	## Banshee (2026-10-09, Kademe 15, belgeden): Can 300.000 Kalkan 480.000, 3x boy. Soğurma ve hasar belgede YOK -> benim seçimim: soğurma %90, atılış 120 (= contact_damage), çığlık 130 (banshee_boss.gd).
	## Uçan Şeytan (2026-10-09, FİNAL, belgeden AYNEN): Can 1.000.000 Kalkan 1.200.000 Soğurma %90; normal saldırı 150 (ateş topu 200 + yanma 50/sn, kozmik ışın 100/0,5 sn demon_boss.gd'de); "4 kat büyük" -> scale 4.0.
	"ucansetan1": {"health": 1000000.0, "shield": 1200000.0, "protection": 0.9, "damage": 150.0, "reward_ref": "rontgen3", "scale": 4.0},
	## 2026-10-10 (kullanıcı: "banshee çok güçsüzdü, boyutunu %30 küçültüp daha agresif daha hızlı olmalı, hasarını 2 kat arttır"): scale 3.0 -> 2.1, atılış 120 -> 240 (çığlık 130 -> 260 banshee_boss.gd).
	## 2026-10-19 (kullanıcı: "bansheenin boyutunu %30 küçültüp hasarını %40 arttır"): scale 2.1 -> 1.47, atılış 240 -> 336 (çığlık 260 -> 364).
	"banshee1": {"health": 300000.0, "shield": 480000.0, "protection": 0.9, "damage": 336.0, "reward_ref": "rontgen3", "scale": 1.47},
	## ZEHİRLİ GONCA (madde 682, 2026-11-14, Kara Bataklık K5; kullanıcı: "oldukça zor bir boss olmalı"): can/kalkan yuva tablosundan (BOSS_SLOT_OVERRIDES), soğurma %92
	## (doğrudan vuruş zayıf: asıl yol yavrularını öldürmek - her Filiz ölümü canından VE kalkanından pay keser, gonca_boss.gd DRAIN_*). Normal saldırı = ısırık + zehir.
	"gonca1": {"health": 50000.0, "shield": 60000.0, "protection": 0.92, "damage": 90.0, "reward_ref": "iskelet3", "scale": 1.4},
	## MEDUSA (madde 682, 2026-11-14, Altın Kumlar K10 = son boss; kullanıcı: "çok zor olsun öldürmesi"): yuva değerinin üstünde (BOSS_SLOT_OVERRIDES), soğurma %90,
	## normal saldırı (yılan ısırığı) 180; bakış / yılan kırbacı hasarları medusa_boss.gd'de.
	"medusa1": {"health": 360000.0, "shield": 480000.0, "protection": 0.9, "damage": 180.0, "reward_ref": "rontgen3", "scale": 1.9},
	## ÜÇ KARDEŞ (2026-11-14, ana harita K10 = son boss; kullanıcı: "oyundaki en zor boss olmalı"): kardeş başına can/kalkan BOSS_SLOT_OVERRIDES'ta (toplam 420.000 / 540.000 =
	## Medusa'nın %17 / %12 üstü, üç ayrı gövdeye bölünmüş). Normal saldırı = temas (Kılıç 160, Ok 120, Büyü 130); yetenek hasarları kardes_boss.gd. Bir kardeş ölünce kalanlar öfkelenir.
	## scale 2.2: 64 px'lik insan sprite'ı Goblin 3'ün ~2 katı; 1 sanat px ~ 2 dünya px (efektler kardes_sheet_fx.gd ART ile aynı yoğunlukta)
	## madde 868 (ada denge planı 2026-12-01; kayıt: 3 kişilik ekip 92 sn'de öldü, hiçbir kardeş düşmedi): soğurma %90 -> %75, ek oyuncu başı
	## can/kalkan +%50 -> +%35 ("coop_defense", _apply_fixed_boss_stats), can/kalkan ve hasar aşağıdaki tablolarda.
	"kardes_kilic1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 160.0, "reward_ref": "rontgen3", "scale": 2.2, "coop_defense": 0.35},
	"kardes_ok1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 120.0, "reward_ref": "rontgen3", "scale": 2.2, "coop_defense": 0.35},
	"kardes_buyu1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 130.0, "reward_ref": "rontgen3", "scale": 2.2, "coop_defense": 0.35},
}

## KADEME YUVASI BOSS STATLARI (madde 597, PLAN bölüm 2/5b; BAŞLANGIÇ DEĞERLERİ = planı yazanın tahmini, gerçek koşu kayıtlarından hesaplandı, kullanıcı oynayıp ayarlar):
## boss HANGİ kademede doğarsa o yuvanın can/kalkanı geçerli (FIXED_BOSS_STATS'taki eski kademeye göre yazılı sayıların yerine). Soğurma/boyut/ödül referansı
## FIXED_BOSS_STATS'ta bossun KENDİSİNDE kalır. Sonsuz dalga bossları (kademe > LAST_TIER) bu tabloya girmez: FIXED_BOSS_STATS sayılarını + dalga çarpanını kullanır.
const BOSS_SLOT_STATS := {
	5: {"health": 50000.0, "shield": 60000.0},
	10: {"health": 300000.0, "shield": 400000.0},
}
## Yuva değerini bossa özel ezen satırlar: boss kimliği -> kademe -> {health, shield}. (Yeraltı Canavarı: kayıtlarda K5'teki 8 kalıcı ölümün 8'i bu bossun uzvundan.)
const BOSS_SLOT_OVERRIDES := {
	"underground1": {5: {"health": 36000.0, "shield": 44000.0}},
	"medusa1": {10: {"health": 360000.0, "shield": 480000.0}}, ## madde 682: son boss yuvanın %20 üstünde ("çok zor olsun")
	## Üç Kardeş: kardeş başına (üçü birlikte 315.000 / 405.000; madde 868: 140.000 / 180.000 -> -%25)
	"kardes_kilic1": {10: {"health": 105000.0, "shield": 135000.0}},
	"kardes_ok1": {10: {"health": 105000.0, "shield": 135000.0}},
	"kardes_buyu1": {10: {"health": 105000.0, "shield": 135000.0}},
}
## Boss betiklerindeki hasar sabitleri ESKİ kademeye göre yazılı; yeni yuvaya göre hasar = eski x (3 + 2,2 x yeni) / (3 + 2,2 x eski) (oyuncu canı büyümesiyle örtüşür:
## vuruş başına can yüzdesi eski kademesindekiyle aynı kalır). Çarpan TEK tabloda: boss betikleri `boss_damage_mult` metasından okur (sabitleri tek tek elle değiştirme).
const BOSS_HOME_TIER := {
	"minotaur1": 3, "underground1": 5, "balkabagi1": 8, "wendigo1": 12, "banshee1": 15, "ucansetan1": 16,
	"gonca1": 5, "medusa1": 10, ## madde 682: sabitleri kendi yuvalarına göre yazıldı (çarpan 1,0)
	"kardes_kilic1": 10, "kardes_ok1": 10, "kardes_buyu1": 10, ## Üç Kardeş: kardes_boss.gd sabitleri K10'a göre
}
## Boss kimliği başına yuva hasar çarpanına EK elle çarpan (Yeraltı Canavarı uzuvları x0,8: asit 110 -> 88, savurma 130 -> 104; kimliğin yuvaya göre çarpanına çarpılır).
const BOSS_SLOT_EXTRA_DAMAGE := {
	"underground1": {5: 0.8},
	## madde 868: Üç Kardeş temas + bütün yetenekleri x0,75 (meteor 300 -> 225, kasırga 230 -> 172; tek vuruş oyuncu canının yarısını almasın)
	"kardes_kilic1": {10: 0.75}, "kardes_ok1": {10: 0.75}, "kardes_buyu1": {10: 0.75},
}


## Boss `id`'nin `slot_tier` kademesindeki hasar çarpanı (betiklerdeki sabit hasarlara çarpılır). Yuva dışı kademede (sonsuz dalga, test) 1,0.
static func boss_slot_damage_mult(id: String, slot_tier: int) -> float:
	if not BOSS_SLOT_STATS.has(slot_tier) or not BOSS_HOME_TIER.has(id):
		return 1.0
	var home: float = float(BOSS_HOME_TIER[id])
	var mult: float = (3.0 + 2.2 * float(slot_tier)) / (3.0 + 2.2 * home)
	return mult * float(BOSS_SLOT_EXTRA_DAMAGE.get(id, {}).get(slot_tier, 1.0))


## Bossun `slot_tier` kademesinde kullanılacak nihai stat satırı: FIXED_BOSS_STATS + yuva can/kalkanı + yuva hasar çarpanı. Host (_setup_boss_enemy) ve istemci AYNI işlevi çağırır.
static func boss_fixed_stats(id: String, slot_tier: int) -> Dictionary:
	var fixed: Dictionary = FIXED_BOSS_STATS.get(id, {}).duplicate()
	if fixed.is_empty() or not BOSS_SLOT_STATS.has(slot_tier):
		return fixed
	var slot: Dictionary = BOSS_SLOT_OVERRIDES.get(id, {}).get(slot_tier, BOSS_SLOT_STATS[slot_tier])
	fixed["health"] = float(slot["health"])
	fixed["shield"] = float(slot["shield"])
	fixed["damage"] = float(fixed["damage"]) * boss_slot_damage_mult(id, slot_tier)
	return fixed


## BOSS MİNYONLARI (kullanıcı isteği 2026-10-09, Balkabağı Kafa): stat çarpanları - can/kalkan = o kademedeki sıradan yaratığın ("hp" oranı), hız = sıradan yaratığa göre ("speed" çarpanı).
## Doğuş spawn_summon'da: sıradan yaratık gibi kademe ölçeği + kalkan + global çarpan, sonra bu oranlar; ödüller küçültülür ("reward").
const SUMMON_STATS := {
	## 2026-10-19 (kullanıcı: "balkabağı kafanın balkabakları ve yarasaları tek yiyor, güçlerini 2 katına çıkar"): hp 0.7 -> 1.4 (kabak), 0.3 -> 0.6 (yarasa); kalkan da aynı oranda. Hasar/hız/ödül AYNI.
	"kabak1": {"hp": 1.4, "speed": 1.2, "reward": 0.3},
	"yarasa1": {"hp": 0.6, "speed": 1.3, "reward": 0.3, "damage": 4.0}, ## damage: ısırık hasarı çarpanı (2026-10-10: Balkabağı hasarı x2; 2026-10-19: x4 = bir kat daha, kanama 10/sn aynı)
	## Filiz (madde 682, Zehirli Gonca'nın tohumundan): yerinden kıpırdamaz (hız 0), sıradan yaratıktan dayanıklı, ısırığı x2 + zehir (gonca_filiz.gd).
	"filiz1": {"hp": 1.6, "speed": 0.0, "reward": 0.25, "damage": 2.0},
}

## Boss havuzuna bağlı solucan UZUVLARI: sıradan yaratık değil - tier ölçeği / kalkan / global çarpan / ödül YOK (kendi eşiği sahnede, hasarı bossa gider; bkz. worm_limb.gd).
## Hem host (underground_boss.gd _spawn_limb) hem istemci (_rpc_client_spawn_creature) bu kimlikleri çarpansız kurar.
const LIMB_IDS := ["sandworm1"]

## ESKİ ayrı Final kademesi (16) madde 597'de KALDIRILDI: son boss artık LAST_TIER'ın bossu (NEW_BOSS_TIERS[LAST_TIER]); ölünce zafer.
## (FINAL_TIER / NEW_FINAL_BOSSES / FINAL_CREATURES / new_final_enabled / Final kapısı yok; "Final" geçen alan adları [_final_spawned, _final_bosses]
## artık "son boss doğdu / son bossların düğümleri" anlamında.)

## Kademe atlama hızı %200 yavaşlatıldı (yani her kademe eskisinin 3 katı
## sürüyor, 50 -> 150) - oyun çok hızlı ilerleyip bosslar aniden geliyordu.
## Kullanıcı isteği (yeni tur): "yüksek kademelerin gelme hızı %50 artsın" -
## 150 -> 100 (süre /1.5, yani atlama hızı %50 arttı).
## Kullanıcı isteği (2026-10-10): "kademeler çok kısa sürüyor daha uzun sürmeli %50 civarı" - 100 -> 150. Bu sayıyı kopyalayan YERLER (hepsi birlikte
## değişmeli, testle eşitlikleri sınanır - test_tier_pacing): merchant_shop_screen.gd MERCHANT_PRICE_TIER_DURATION (fiyat kademesi), enemy.gd
## TIME_HEALTH_GROWTH_START (Kademe 3'ün başı = 2 x tier_duration) ve difficulty_ramp (zamana bağlı doğuş sıklığı: kademe başına eğri aynı kalsın diye x100/150).
@export var tier_duration: float = 150.0 ## seconds spent in each Kademe
@export var boss_trigger_fraction: float = 0.75 ## how far into a tier its boss fires

## Regular spawn-rate pacing - unrelated to WHICH creature spawns (that's the
## tier roster above), just how often and how many can be alive at once.
## DÜZELTME (kullanıcı isteği: "yaratık spawnını %150 arttır") - base_interval/
## min_interval ÷2.5, max_concurrent_enemies/EXTRA_PLAYER_ENEMY_CAP ×2.5.
## DÜZELTME (kullanıcı bildirimi: "yaratık sayısını arttırdıktan sonra oyun
## çok kasmaya başladı") - kök neden: 158 eşzamanlı CharacterBody2D (her biri
## kendi AI/fizik/çarpışma işini yapan) + çok oyunculuda bunların HEPSİNİN
## her _broadcast_enemy_states_with_interest_management turunda taranması -
## hem CPU hem ağ tarafında gerçek bir maliyet.
## DÜZELTME (kullanıcı bildirimi: "%100'e düşürdükten sonra bile hala kasıyor,
## optimize edemez misin") - %150 VE %100 ikisi de kasıyordu ama GERÇEK kök
## neden bu iki sabit DEĞİLDİ: enemy.gd'deki yaratık-yaratık ayrışma hesabı
## O(n²) idi (bkz. o dosyadaki ENEMY_SEPARATION_GAP üstündeki DÜZELTME notu -
## artık ızgara/grid tabanlı, O(n)'e yakın). O kök neden düzeltildiği için
## spawn artışı kullanıcının ASIL istediği %150'ye (×2.5) geri getirildi -
## darboğaz sayının kendisi değil, algoritmaydı.
## Kullanıcı bildirimi (2026-09-24): "Yaratıklar çok hızlı artıyor daha yavaş zorlanmalı oyun" - başlangıç
## aralığı 0.6 -> 0.9 (SPAWN_RATE_MULT sonrası ilk dakikada 0.4sn -> 0.6sn, dakikada ~150 -> ~100 spawn).
## min_interval (nihai/geç oyun yoğunluğu) DEĞİŞMEDİ - sadece oraya varış yavaşladı (bkz. difficulty_ramp).
@export var base_interval: float = 0.9
@export var min_interval: float = 0.16
## DÜZELTME (kullanıcı bildirimi: "yaratıklar çok hızlı bir şekilde çoğalıyorlar
## ve aşırı fazla oluyorlar, biraz daha yavaş ilerlemesi gerek") - eskiden
## 0.006 ile spawn aralığı base_interval'den min_interval'e (0.6 -> 0.16)
## sadece ~73 saniyede (t * difficulty_ramp), yani tier_duration=100sn olan
## Kademe 1 BİLE bitmeden, iniyordu - maçın geri kalan ~24 dakikası boyunca
## zaten en yüksek yoğunlukta düz gidiyordu. Yarıya indirilince aynı tavana
## (0.16sn, hâlâ AYNI nihai zorluk) ~147 saniyede (Kademe 2 civarı) ulaşılıyor -
## erken oyun daha kademeli hissettiriyor, nihai zorluk değişmedi.
## SONRAKİ TUR (kullanıcı bildirimi 2026-09-24: "Yaratıklar çok hızlı artıyor daha yavaş zorlanmalı oyun") -
## 0.003 ile tavana hâlâ ~2.5 dakikada (Kademe 2) varılıyordu. 0.001 + yeni base_interval 0.9 ile
## 0.9 -> 0.16 inişi ~740 saniye (~12 dk, Kademe 8 civarı) sürüyor - aynı nihai zorluk, çok daha yavaş yol.
## KADEME 3 DENGE TURU (kullanıcı bildirimi 2026-10-06: "kademe 3'ten sonra oyun oynanamayacak kadar zorlaşıyor, öncesi aşırı kolay - arada bariz fark"):
## 0.001 -> 0.0006. Ölçüm (tools yok, gerçek koddan: yaratık canı x doğuş sıklığı = "saniyede öldürülmesi gereken can"): Kademe 3->8 arası
## doğuş sıklığı x3.9 (2.3 -> 9.1/sn) artıp yaratık canı da x6 artıyordu (toplam x24). 0.0006 ile aynı aralıkta doğuş x1.65 (2.0 -> 3.3/sn);
## 0.16 tavanına ~1230 sn'de (Kademe 12) varılır. Kademe 1-2'de doğuş en fazla ~%8 azalır (zaten kolay), zorlaşan hiçbir şey yok.
## 2026-10-10: Kademe süresi 100 -> 150 sn olunca doğuş sıklığının KADEME BAŞINA eğrisi eskisiyle aynı kalsın diye 0.0006 -> 0.0004 (x100/150): eğri saniyeye bağlı,
## yoksa her Kademe'deki yoğunluk %50 artardı (kullanıcı kademeleri UZATMAK istedi, zorlaştırmak değil). 0.16 tavanına ~1850 sn'de (yine Kademe 12) varılır.
@export var difficulty_ramp: float = 0.0004
## Kullanıcı isteği: "yaratık sayısını %50 arttır" - eskiden 42, ×1.5 (63).
## Kullanıcı isteği: "yaratık spawnını %150 arttır" - 63 -> 158 (×2.5).
## DÜZELTME (kullanıcı bildirimi: optimizasyonlar sonrası bile hâlâ kasıyor,
## "şimdilik spawn sınırını 90'a düşürelim") - 158 -> 90. Performans
## iyileşmeleri (bkz. enemy.gd ayrışma ızgarası/throttle/sqrt düzeltmeleri)
## kalıcı ve gerçek (Profiler: kare süresi 39.52ms -> 18.38ms'e indi), ama
## yine de yeterli hissettirmedi - kullanıcı daha fazla algoritma ayarı
## yerine tavanı doğrudan düşürmeyi tercih etti.
## SONRAKİ TUR (kullanıcı isteği: "maksimum yaratık spawnını 150 yap tekrar
## bişey denicem") - performans düzeltmeleri kalıcı olduğu için (yukarıdaki
## not) tavan tekrar denemek amacıyla 90 -> 150 yükseltildi. EXTRA_PLAYER_
## ENEMY_CAP (aşağısı) BİLEREK dokunulmadı - sadece bu tek sayı istendi.
## SONRAKİ TUR (kullanıcı isteği: "maksimum yaratık sayısını 80'e düşür") -
## 150 -> 80. EXTRA_PLAYER_ENEMY_CAP yine BİLEREK dokunulmadı - sadece bu
## tek sayı istendi.
## SONRAKİ TUR (kullanıcı isteği: "yaratık sayısını ciddi artır", perf
## çalışması sonrası) - enemy.gd'deki ayrışma artık toplu/düz dizi üzerinden
## hesaplanıyor VE oyuncudan uzak yaratıklar LOD ile neredeyse bedava (bkz.
## enemy.gd ENEMY_LOD_NEAR_RADIUS_SQ notu), yani eski 80/150 denemelerindeki
## darboğaz büyük ölçüde ortadan kalktı. 80 -> 220, SONRA kullanıcı isteğiyle
## 220 -> 200 (test için yuvarlak sayı) - hâlâ SADECE bir test değeri,
## profiler'la ölçüp gerekirse yine kullanıcı tercihine göre ayarlanmalı.
## 2026-09-25: bu artık 5 OYUNCULU oyunun tavanı - daha az oyuncuda düşer (bkz. player_enemy_cap).
## Kullanıcı isteği (2026-09-27): "yaratık sayısı singleplayerda 100 sonrasında her oyuncu için +20 olsun (can kalkan
## oranlarına dokunma)" - artık bu TEK OYUNCULU tavan; her ek oyuncu ENEMY_CAP_PER_EXTRA_PLAYER ekler (bkz. player_enemy_cap).
## Kullanıcı isteği (2026-10-03, C++ EnemyWorld yeniden yazımından sonra): "yaratık sınırını 500'e yükselt" - 100 -> 500.
## Oyuncu başı +20 ve kademe kısması (_tier_crowding_scale) BİLEREK aynı kaldı.
## Kullanıcı isteği (2026-10-04): "maksimum spawnlanabilecek yaratık sayısını 250 ile sınırla, oyuncu başına bu sınır 50 artsın" -
## 500 -> 250, ek oyuncu başı +20 -> +50 (ENEMY_CAP_PER_EXTRA_PLAYER). Kademe kısması (_tier_crowding_scale) aynı kaldı.
## Kullanıcı isteği (2026-10-10): "oyundaki maksimum yaratık sayısını 100'e düşür, oyuncu başına 20 artsın; yaratıkların hasarı ve can kalkanı da %50 artsın" -
## 250 -> 100 ve ek oyuncu başı +50 -> +20 (ENEMY_CAP_PER_EXTRA_PLAYER). Kademe kısması (_tier_crowding_scale) aynı kaldı. Hasar/can/kalkan +%50: CREATURE_STAT_BOOST.
## 2026-10-10 (2. tur, kullanıcı: "maksimum yaratık sayısını 150 yapıp oyuncu başına 30 artması ile değiştir"): 100 -> 150, ek oyuncu başı +20 -> +30.
## 2026-10-17 (kullanıcı: "yaratıkların sayısını ve oyuncu başına artan yaratık sayısını %30 azalt"): 150 -> 105, ek oyuncu başı +30 -> +21 (1/2/3/4/5 oyuncu: 105/126/147/168/189).
## 2026-11-09 (kullanıcı: "yaratık sayısını 120'ye yükselt, oyuncu başına fazladan 45"): 105 -> 120.
@export var max_concurrent_enemies: int = 120
## Multiplayer enemy scaling: solo keeps the original cap; each additional
## player adds room for more creatures and slightly increases spawn frequency.
## Kullanıcı isteği: "oyuncu başına yaratık sayısı %50 [artsın]" - eskiden 18, ×1.5 (27).
## Kullanıcı isteği: "yaratık spawnını %150 arttır" - 27 -> 68 (×2.5).
## DÜZELTME (kullanıcı isteği: "spawn sınırını 90'a düşürelim") - 68 -> 39,
## max_concurrent_enemies ile AYNI oranda (158->90, ~×0.57) küçültüldü.
## SONRAKİ TUR (perf çalışması sonrası, bkz. max_concurrent_enemies üstündeki
## not) - max_concurrent_enemies ile AYNI oranda (şimdi 200/80) yükseltildi,
## yine sadece başlangıç test değeri.
## KALDIRILDI (kullanıcı isteği 2026-09-25): eskiden tavan = 200 + (oyuncu - 1) x 98 idi (5 oyuncuda 592). Yeni kural:
## "maksimum yaratık sayısı 5 oyuncu varken olsun; 4 oyuncuda 180, 3'te 160, 2'de 140, tek oyunculuda 120" -
## max_concurrent_enemies (200) artık 5 oyuncunun tavanı, her eksik oyuncu için ENEMY_CAP_STEP_PER_MISSING_PLAYER düşer.
## 2026-09-27: yeni kural - tek oyuncu max_concurrent_enemies (100), her ek oyuncu +20 (2 -> 120, 3 -> 140, 4 -> 160...).
## 2026-11-07 (savaş görsel karmaşası, madde 425/435): ek oyuncu başı +50 -> +30 (1/2/3/4/5 oyuncu: 105/135/165/195/225). Tek oyuncu 105 aynı.
const ENEMY_CAP_PER_EXTRA_PLAYER := 45 ## 2026-11-09: 30 -> 45 (1/2/3/4/5 oyuncu: 120/165/210/255/300); 2026-11-07: 50 -> 30; 2026-10-19: 21 -> 50 (kullanıcı: "oyuncu başına yaratık artışını 50ye yükselt"); 2026-10-10: 50 -> 20 -> 30; 2026-10-17: 30 -> 21 (-%30)
## Kullanıcı isteği (2026-09-24 denge turu: "her kademe için oyuncu başına %30 spawn ve %50 can") - 0.25 -> 0.30.
const EXTRA_PLAYER_SPAWN_RATE := 0.30
@export var min_spawn_distance: float = 480.0
@export var max_spawn_distance: float = 640.0

## Kullanıcı isteği: "yaratıklar rasgele yönlerden rasgele sürelerde
## spawnlansın, özellikle karakterlerin gittiği yönlerde karakterin yolunu
## kesecek şekilde spawnlanmalar olmalı ekranın dışından" - min/max_spawn_
## distance zaten ekranın dışında kalacak kadar büyük (bkz. kamera zoom'u),
## bu yüzden "ekranın dışından" kısmı zaten sağlanıyordu; eksik olan
## "oyuncunun gittiği yöne doğru" kısmıydı - bkz. _anchor_movement_direction/
## _random_spawn_position'daki bias_dir parametresi.
const DIRECTIONAL_SPAWN_CHANCE := 0.6 ## bu olasılıkla dar bir açıda ÖNDEN, kalanı eskisi gibi tam rastgele 360°
const DIRECTIONAL_SPAWN_ARC_DEG := 100.0 ## yön-yanlı spawn'ın merkez yönün etrafında kaç derecelik bir yelpazeye yayılabileceği

## Kullanıcı isteği: "tüm yaratıkların canını ve kalkanını %10 azalt ancak tekrar spawnlanma hızlarını
## arttır" - _current_interval() bu çarpana bölünür (1.5 = %50 daha sık). Çarpan burada (export'lardan
## AYRI) tutuluyor ki sahnede/ayarlarda ezilmiş base_interval/min_interval değerleri bunu etkisiz kılmasın.
const SPAWN_RATE_MULT := 1.5

## Kullanıcı isteği: "davranışsal olarak gittiğim yönlerdeki duvarların arkasında hızlı hızlı çok sayıda
## spawnlanıp önünü kesmeye çalışsınlar oyuncuların" - oyuncu HAREKET EDERKEN, gittiği yönün önündeki bir
## orman duvarının ARKASINDA (düz çizgi duvara çarpan, dolayısıyla sisle de gizli bir nokta) bir pusu kümesi
## belirir. Duvar-arkası uygun nokta bulunamazsa (açık arazi) küme normal halka noktasında doğar. Dalga sisteminde (madde 837)
## AMBUSH_PACK_CHANCE = bir dalga kümesinin pusu noktasına kurulma olasılığı; AMBUSH_PACK_MIN..MAX yalnız dalga büyüklüğüne eklenen
## pusu payını hesaplar (eski sürekli doğuşta paketin getirdiği fazladan yaratık sayısı korunsun diye, bkz. _wave_size).
const AMBUSH_PACK_CHANCE := 0.45
const AMBUSH_PACK_MIN := 2
const AMBUSH_PACK_MAX := 4
const AMBUSH_ARC_DEG := 80.0 ## pusu noktası, oyuncunun gittiği yönün etrafında bu yelpazede aranır
const AMBUSH_EXTRA_DISTANCE := 200.0 ## max_spawn_distance'ın ÖTESİNDE de aranır (duvarın arkası daha uzakta olabilir)
const AMBUSH_ATTEMPTS := 14 ## duvar-arkası nokta için rastgele deneme sayısı


## Kullanıcı isteği: "karakter çok güçlüyse normalden daha fazla
## spawnlansın" - takım seviyesi o anki Kademe için "beklenenden" epey
## yüksekse (oyuncular zorluğa göre fazlasıyla güçlenmiş demektir) her
## tetiklenişte normal TEK yaratığın yanına ekstra yaratıklar da eklenir.
## Kullanıcı isteği (2026-09-24 denge turu): 2.5 -> 4. Gerçekte Kademe başına ~5 seviye atlandığı için 2.5 ile mekanizma
## hep maksimumda (+4) çalışıyor, güçlü/zayıf takımı ayırt etmiyordu.
const POWER_LEVEL_PER_TIER := 4.0 ## bu Kademe'de "normal" sayılan kabaca takım seviyesi
const POWER_EXTRA_SPAWN_PER_LEVELS_OVER := 4.0 ## beklenenin kaç seviye üstünde her ekstra yaratık gelir
const POWER_MAX_EXTRA_SPAWNS := 4 ## tek tetiklenişte eklenebilecek en fazla ekstra yaratık

## DÜZELTME (kullanıcı isteği: "bosslar fazla güçsüz ve öldürmek ödüllendirici
## değil, statları artmalı") - hem can hem hasar belirgin şekilde arttırıldı
## (hasar önceki turda "tek vuruşta öldürme hissini azaltmak" için 2.4'ten
## 1.8'e düşürülmüştü, şimdi eskisinden de güçlü bir değere çıkarıldı).
## Kullanıcı isteği: "bossların dayanıklılığını %300 arttır (zırh/can/kalkan)"
## - can için BOSS_HEALTH_MULT ×4 (eskiden 11.0), zırh için aşağıdaki
## BOSS_ARMOR_BASE/PER_TIER ×4, kalkan için BOSS_SHIELD_RATIO ×4. Hasara
## (BOSS_DAMAGE_MULT) dokunulmadı, istek sadece dayanıklılıkla ilgiliydi.
## Kullanıcı isteği (İKİNCİ tur): "Bossların canını %100 arttır ve kalkan
## soğurmasını %90 düzeyine getir." - bir önceki turun ("can %100 ve kalkan
## %200 artış, soğurma %85'e sabitleme") ÜSTÜNE, yeniden:
## - BOSS_HEALTH_MULT 88.0 -> 176.0 (yine tam %100 artış, bu turun canı bir
##   önceki turun canının iki katı).
## - BOSS_SHIELD_PROTECTION 0.85 -> 0.90 (bu tur SADECE soğurma oranıyla
##   ilgili - kalkan HAVUZU/BOSS_SHIELD_RATIO'ya dokunulmadı, önceki turdan
##   kalan miktar aynen korunuyor).
## Kullanıcı isteği (ÜÇÜNCÜ tur): "bossların kalkanı %20 canı da %10
## azalsın" - BOSS_HEALTH_MULT 176.0 -> 158.4 (×0.9), BOSS_SHIELD_RATIO
## (aşağıda) 7.8 -> 6.24 (×0.8). İki değer BİRBİRİNDEN BAĞIMSIZ ayrı ayrı
## yüzdeyle çarpıldı (kalkan havuzu = max_health × ratio olduğu için, bkz.
## enemy.gd enable_item_shield, ikisini ÜST ÜSTE bindirmek 2. turun istediği
## %20'den daha fazla bir kalkan düşüşüne yol açardı).
## Kullanıcı isteği (DÖRDÜNCÜ tur): "bossların canını ve kalkanını %20 düşür (şuanki değerlerini direkt %20
## azalt)" - BOSS_HEALTH_MULT 158.4 -> 126.72 (×0.8). Boss kalkan havuzu max_health × BOSS_SHIELD_RATIO'dan
## TÜRETİLDİĞİ için (bkz. enemy.gd enable_item_shield) kalkan da kendiliğinden tam %20 iner - BOSS_SHIELD_RATIO
## BİLEREK değiştirilmedi (ikisi de çarpılsaydı kalkan %36 düşerdi, üçüncü turdaki notla AYNI tuzak).
## Bosslar ayrıca aşağıdaki "tüm yaratıklar %10" azaltmasına (HEALTH_SHIELD_MULT) DAHİL EDİLMEDİ, kendi
## çarpanları BOSS_HEALTH_SHIELD_MULT: iki azaltma üst üste binip %28 düşüş yapmasın, "direkt %20" olsun.
## Kullanıcı isteği (BEŞİNCİ tur): "Bossların canını %15 kalkanını %10 azalt" - BOSS_HEALTH_MULT 126.72 ->
## 107.712 (×0.85). Boss kalkan havuzu max_health × BOSS_SHIELD_RATIO'dan türetildiği için can düşünce kalkan da
## kendiliğinden %15 iner; kalkanın toplamda TAM %10 azalması için BOSS_SHIELD_RATIO aşağıda
## 1.3 × 0.9 / 0.85 yapıldı (yeni kalkan = 0.85 can × oran = eski kalkanın 0.9'u). Dördüncü turdaki "ikisini
## birden çarpma" tuzağının tersi: burada iki yüzde FARKLI olduğu için oran ayrıca ayarlanmak ZORUNDA.
## Kullanıcı isteği: "Bossların hasarını %10 arttırıp tüm yaratıkların hasarını %10 azalt" - BOSS_DAMAGE_MULT
## 2.4 -> 2.64 (×1.1), GLOBAL_DAMAGE_BUFF (aşağıda) 1.68 -> 1.512 (×0.9). GLOBAL_DAMAGE_BUFF _apply_global_buff
## ile bosslara da uygulandığı için bosslar için net etki ×1.1 × 0.9 = ×0.99 (kullanıcı sırasıyla "arttırıp ...
## tüm yaratıkların azalt" dedi); normal yaratıklar tam ×0.9.
const BOSS_HEALTH_MULT := 107.712 ## eskiden 126.72
## Kullanıcı isteği (2026-09-24 denge turu: "Kademe 3 ve öncesi de dahil hepsi +%60") - boss vuruşu Kademe 15'te bile sıradan
## bir geç oyun yaratığı kadardı. 2.64 -> 4.224 (x1.6), tüm bosslar.
const BOSS_DAMAGE_MULT := 4.224 ## eskiden 2.64
const BOSS_SCALE_MULT := 1.7

## Item shield (see enemy.gd's enable_item_shield): kullanıcı isteği -
## "yaratıkların kalkan miktarı can miktarlarından daha fazla olmalı ve
## kalkanları onların aldığı hasarı %40 azaltmalı SADECE" - hem normal hem
## boss yaratıklarda emilim oranı artık SABİT %40 (eskiden normal %50,
## boss %70 idi), ve kalkan havuzu artık max_health'ten BÜYÜK (ratio > 1.0,
## eskiden ikisi de 1.0'ın altındaydı) - shield_ratio, (tier/boss'a göre
## zaten ölçeklenmiş) max_health'in bir katsayısı.
##
## Kullanıcı isteğiyle (yeni tur): "yaratıklar aşırı dayanıklı, öldürmek çok
## zor" - kalkanın hem emilim oranı hem havuz büyüklüğü biraz aşağı çekildi
## (kalkan hâlâ var ve hâlâ candan büyük, ama eskisi kadar "ekstra can
## katmanı" hissi vermiyor).
const REGULAR_SHIELD_MIN_TIER := 3
const SHIELD_PROTECTION := 0.6 ## 2026-10-13 (kullanıcı isteği): %30 -> %60 (Kademe 3'ten kademeli açılır, bkz. SHIELD_PHASE_IN_TIERS; Kademe 7'de tam). Eskiden 0.4
## DÜZELTME (kullanıcı isteği: "bossların kalkanlarının hasar soğurmasını
## %70'e yükselt") - bosslar bir süredir normal yaratıklarla AYNI SHIELD_
## PROTECTION'ı (bkz. yukarıdaki yorum geçmişi - eskiden bosslarda zaten
## %70'ti, sonra %30'a birleştirilmişti) kullanıyordu. Artık tekrar ayrı,
## boss'a özel bir emilim oranı var.
## Kullanıcı isteği (İKİNCİ tur): "kalkan soğurmasını %90 düzeyine getir." -
## eskiden %85'ti (bkz. yukarıdaki geçmiş notlar), artık boss kalkanı her
## vuruşun %90'ını emiyor. NORMAL yaratıkların oranı (SHIELD_PROTECTION)
## BİLEREK değiştirilmedi - istek sadece bosslarla ilgili.
## NOT: emilim oranı yükseldikçe kalkan havuzu DAHA ÇABUK tükenir (her vuruşun
## daha büyük kısmı kalkandan gider) ama can o oranda daha az hasar alır;
## bu yüzden oranla birlikte BOSS_SHIELD_RATIO da yeterince büyük olmalı -
## yoksa boss, kalkanı bitmeden canı biter ve kalkan boşa gider.
const BOSS_SHIELD_PROTECTION := 0.90
const REGULAR_SHIELD_RATIO := 1.15 ## eskiden 1.3 - kalkan canından %15 daha fazla


## Normal yaratığın bu Kademe'deki kalkan soğurması: Kademe 3'ten itibaren kademeli (bkz. SHIELD_PHASE_IN_TIERS). 0 = kalkan yok (Kademe 1-2).
static func regular_shield_protection(tier: int) -> float:
	if tier < REGULAR_SHIELD_MIN_TIER:
		return 0.0
	return SHIELD_PROTECTION * clampf(float(tier - REGULAR_SHIELD_MIN_TIER + 1) / float(SHIELD_PHASE_IN_TIERS), 0.0, 1.0)


## Kademe 1-2 kesintisi (EARLY_TIER_DURABILITY_CUT) ve Kademe 3-5'te yumuşayarak kalkması (EARLY_CUT_TAPER); sonrası 1.0. Boss olmayan yaratıklar için.
static func early_durability_cut(tier: int) -> float:
	if tier >= 1 and tier <= EARLY_TIER_MAX:
		return EARLY_TIER_DURABILITY_CUT
	return float(EARLY_CUT_TAPER.get(tier, 1.0))


## Normal yaratık hasar çarpanı: Kademe 3-5'te EARLY_CUT_TAPER (0.85/0.90/0.95), diğer Kademelerde 1.0 (Kademe 1-2'nin hasarı hiç değişmedi).
static func early_damage_taper(tier: int) -> float:
	return float(EARLY_CUT_TAPER.get(tier, 1.0))


## Yaratığın bu Kademe'deki NİHAİ hasar çarpanı (temas + menzilli): normal yaratıkta early_damage_taper x Kademe 3+ %10 düşüşü, bosslarda
## sadece Kademe 3+ düşüşü (boss hasarı zaten BOSS_PACING'de ayarlı). Kademe 0/geçersiz = 1.0.
static func tier_damage_mult(tier: int, is_boss: bool) -> float:
	if tier < 1:
		return 1.0
	var m: float = 1.0 if is_boss else early_damage_taper(tier)
	if tier >= LATE_TIER_DAMAGE_MIN_TIER:
		m *= LATE_TIER_DAMAGE_MULT
	return m


## Kademe 3+ can/kalkan çarpanı (bkz. LATE_TIER_DURABILITY_MULT) - EARLY_CUT_TAPER ve BOSS_PACING'in ÜSTÜNE biner. Kademe 0/1-2 = 1.0.
static func late_durability_mult(tier: int) -> float:
	return LATE_TIER_DURABILITY_MULT if tier >= LATE_TIER_DAMAGE_MIN_TIER else 1.0


## KADEMEYLE ARTAN DAYANIKLILIK (2026-11-15, kullanıcı: "oyun kolay olmasın" + "yaratık sayısını çok arttırmak istemiyorum, onun yerine
## dayanıklılıklarını arttırsak"; koşu kayıtları: 5 kişilik oyunda boss sonrası kademelerde neredeyse hiç düşme yok, takım aynı kademede bir
## önceki günün 2,5-4 katı hasar veriyor). BOSS OLMAYAN her yaratığın (sıradan + elit) can ve kalkanı Kademe 1'de x1,0'dan son kademede
## x(1 + TIER_TOUGHNESS_AT_LAST_TIER)'e doğrusal büyür: K2 x1,04, K5 x1,18, K8 x1,31, K10 x1,40 (kademe başına ~+%4,4). Hasar, hız, sayı,
## ödül aynı. Geri alınan kalabalık eğrisi düzeltmesinin (K10'da +%37 yaratık) karşılığı. Sonsuz modda (kademe 11+) x1,40'ta kalır -
## oranın üstüne sonsuz modun kendi bileşik artışı biner. Bosslar x1,0 (kendi yuva tabloları var).
const TIER_TOUGHNESS_AT_LAST_TIER := 0.40

static func tier_toughness_mult(tier: int) -> float:
	if tier <= 1:
		return 1.0
	return 1.0 + TIER_TOUGHNESS_AT_LAST_TIER * clampf(float(tier - 1) / float(LAST_TIER - 1), 0.0, 1.0)


## Boss can/hasar çarpanı (bkz. BOSS_PACING). Tabloda olmayan Kademe için 1.0.
static func boss_health_pacing(tier: int) -> float:
	return float((BOSS_PACING.get(tier, [1.0, 1.0]) as Array)[0])


static func boss_damage_pacing(tier: int) -> float:
	return float((BOSS_PACING.get(tier, [1.0, 1.0]) as Array)[1])


## Boss'un kalkan/global çarpanlar ÖNCESİ taban can ve hasarı - host (_spawn_boss_group) ve istemci (_rpc_client_spawn_creature) AYNI formülü
## buradan okur (eskiden iki ayrı kopyaydı; biri değişip diğeri unutulursa istemci bossu farklı canla doğardı).
static func boss_base_stats(id: String, tier: int) -> Dictionary:
	var family: String = ID_FAMILY.get(id, "")
	var mult: Dictionary = FAMILY_MULT.get(family, {"hp": 1.0, "dmg": 1.0})
	return {
		"health": (10.0 + tier * 9.0) * float(mult["hp"]) * BOSS_HEALTH_MULT * boss_health_pacing(tier),
		"damage": (3.0 + tier * 2.2) * float(mult["dmg"]) * BOSS_DAMAGE_MULT * boss_damage_pacing(tier),
	}


## K6-K10 YARATIK BASKISI AYARI (madde 597, PLAN bölüm 5b): güçlü 4 kişilik takım K6-K12'yi rahat geçiyordu; veri gelince (kullanıcı ~10 gerçek oyun oynayınca,
## kullanıcı onayıyla) buradan kademe başına can ve hasar çarpanı sıkılır. BAŞLANGIÇ = hepsi 1,0 (kendiliğinden 1,0'dan farklı YAZMA; her değişiklik BALANCE_REV).
## Kademe ölçeğinden SONRA, kalkandan ÖNCE uygulanır (_enable_regular_shield içinde: tüm doğuş yolları + istemci aynı yerden geçer).
const LATE_PRESSURE := {
	6: {"hp": 1.0, "dmg": 1.0}, 7: {"hp": 1.0, "dmg": 1.0}, 8: {"hp": 1.0, "dmg": 1.0},
	9: {"hp": 1.0, "dmg": 1.0}, 10: {"hp": 1.0, "dmg": 1.0},
}


static func late_pressure(tier: int) -> Dictionary:
	return LATE_PRESSURE.get(tier, {"hp": 1.0, "dmg": 1.0})


func _apply_late_pressure(enemy: Node, tier: int) -> void:
	var lp: Dictionary = late_pressure(tier)
	var hp_mult: float = float(lp["hp"])
	var dmg_mult: float = float(lp["dmg"])
	if hp_mult == 1.0 and dmg_mult == 1.0:
		return
	if enemy.has_method("_ew_wake"):
		enemy._ew_wake() ## uyuyan yaratığa stat yazmadan önce uyandır (CLAUDE.md, madde 267/278)
	enemy.max_health *= hp_mult
	enemy.health = enemy.max_health
	enemy.contact_damage *= dmg_mult
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= dmg_mult
	enemy.health_changed.emit(enemy.health, enemy.max_health)


## Normal yaratığa (Kademe `tier` için) kalkanını verir - tüm doğuş yolları (normal, görev dalgası, debug, istemci RPC) buradan geçer.
func _enable_regular_shield(enemy: Node, tier: int) -> void:
	_apply_late_pressure(enemy, tier)
	if tier >= REGULAR_SHIELD_MIN_TIER and enemy.has_method("enable_item_shield"):
		enemy.enable_item_shield(regular_shield_protection(tier), REGULAR_SHIELD_RATIO)
const BOSS_SHIELD_RATIO := 1.3 * 0.9 / 0.85 ## (BEŞİNCİ tur: can ×0.85, kalkan ×0.9 - bkz. BOSS_HEALTH_MULT üstündeki not) eskiden 1.3. Kullanıcı isteği: "bossların kalkanlarını canlarından %30 daha fazla olacak şekilde dengele" - shield = health * 1.3 (eskiden 6.24, ~6.2x can)

## Tüm düşmanlara uygulanan global güçlendirme çarpanı - kullanıcı isteğiyle
## ("hasarlarının artışını azaltıp dayanıklılıklarını arttıralım") artık
## SAVUNMA (can/kalkan) ve HASAR için AYRI çarpanlar var, tek bir ortak
## çarpan değil. Savunma daha güçlü büyüyor, hasar çok daha yavaş büyüyor.
##
## Kullanıcı isteğiyle (yeni tur): "yaratıklar çok hızlı güçlenip zorlaşıyor
## ve aşırı dayanıklılar öldürmek çok zorlaşıyor" - önceki tur savunmayı
## fazla arttırmış, GLOBAL_DEFENSE_BUFF aşağı çekildi. Hasar çarpanına
## dokunulmadı (bu turun şikayeti hasar değil, dayanıklılık/öldürme süresi).
const GLOBAL_DEFENSE_BUFF := 1.2 ## eskiden 1.45 - can, kalkan için
## Kullanıcı isteği: "yaratıkların can/kalkan oranı %20 artsın" - sadece
## can/kalkan miktarını etkileyen ayrı bir çarpan.
## DÜZELTME (kullanıcı isteği: "yaratıkların canını ve kalkanını %100
## arttır") - 1.2 -> 2.4 (bu tek çarpan GLOBAL_DEFENSE_BUFF ile birlikte
## can/kalkana uygulandığı için, kendisini 2 katına çıkarmak toplam can/
## kalkan çıktısını da tam 2 katına çıkarıyor).
## DÜZELTME (kullanıcı isteği: "tüm yaratıkların canlarını ve kalkanlarını
## %10 arttır") - 2.4 -> 2.64 (×1.1). Bu çarpan boss'lara da _apply_global_
## buff üzerinden uygulandığı için (bkz. o fonksiyon), "tüm" isteği hem
## normal hem boss yaratıkları kapsıyor.
## Kullanıcı isteği: "Tüm yaratıkların canını ve kalkanını %10 azalt" - normal yaratıklar için 2.64 -> 2.376
## (×0.9). Bosslar için bkz. BOSS_HEALTH_SHIELD_MULT.
## Kullanıcı isteği (2026-09-25): "tüm yaratıkların canlarını ve kalkanlarını %15 azaltıp hasarlarını %20 arttır" -
## 2.376 -> 2.0196 (×0.85). Bosslar DAHİL ("tüm"): BOSS_HEALTH_SHIELD_MULT da ×0.85, GLOBAL_DAMAGE_BUFF ×1.2 (o çarpan
## bosslara da uygulanıyor). Bu çarpanlar TÜM spawn yollarının geçtiği tek yerde (_apply_global_buff) - kopya yok.
const HEALTH_SHIELD_MULT := 2.0196
## Bosslara uygulanan can/kalkan çarpanı - normal yaratıkların ESKİ değeri (2.64), yani bosslar "tüm
## yaratıklar %10" azaltmasından muaf (bkz. BOSS_HEALTH_MULT üstündeki not: bosslar TAM %20 azalır).
## 2026-09-25: 2.64 -> 2.244 (×0.85, bkz. HEALTH_SHIELD_MULT üstündeki not).
const BOSS_HEALTH_SHIELD_MULT := 2.244
## 2026-09-25 turunun can/kalkan kesintisi (×0.85). Boss altın/XP ödülü bossun NİHAİ canından hesaplanıyor (bkz.
## _apply_global_buff) - kullanıcı ödül değişikliği istemedi, bu yüzden ödül bu kesintiden ÖNCEKİ can üzerinden
## hesaplanır (ödüller aynen kalır).
const DURABILITY_CUT_2026_09_25 := 0.85
## Kullanıcı isteği (2026-09-25, ikinci tur): "tüm bossların canını ve kalkanını %15 azalt hasarını da %15 azalt" - SADECE
## bosslar, _apply_global_buff'ta can, kalkan (item_shield_max - candan ayrı çarpıldığı için ikisi de TAM %15 iner, üst üste
## binmez) ve temas/menzilli hasara x0.85. Yaratık yetenekleri (asit, lazer...) contact_damage'den türediği için onlar da
## iner. Tüm boss doğuş yolları (normal, geç katılan istemci, debug) bu fonksiyondan geçiyor - kopya yok. Ödül (altın/XP)
## DURABILITY_CUT ile AYNI gerekçeyle bu kesintiden önceki can üzerinden hesaplanır (kullanıcı ödül değişikliği istemedi).
const BOSS_CUT_2026_09_25B := 0.85
## Kullanıcı isteği (2026-09-26): "Tüm yaratıkların canını ve kalkanını %10 azalt" - normal + boss, can ve kalkana
## x0.9 (_apply_global_buff; tüm doğuş yolları oradan geçer). Boss ödülü önceki kesintilerle aynı gerekçeyle bu
## kesintiden ÖNCEKİ can üzerinden hesaplanır (ödüller değişmez).
const DURABILITY_CUT_2026_09_26 := 0.9
## Kullanıcı isteği (2026-09-26, ikinci): "ilk 2 kademedeki yaratıkların canlarını ve kalkanlarını %20 azalt" - Kademe 1-2'de
## doğan (boss olmayan; bu kademelerde boss yok) yaratıklara ek x0.8, can ve kalkana. Kademe 1-2 yaratıklarının şu an kalkanı
## yok (REGULAR_SHIELD_MIN_TIER = 3) ama çarpan kalkana da uygulanır. Kademe apply_tier_scaling ile _apply_global_buff'tan
## ÖNCE atanıyor (tüm doğuş yolları: normal, görev dalgası, pusu, debug).
const EARLY_TIER_DURABILITY_CUT := 0.8
const EARLY_TIER_MAX := 2
## KADEME 3 GEÇİŞ YUMUŞATMASI (kullanıcı bildirimi 2026-10-06, bkz. difficulty_ramp üstündeki ölçüm notu): Kademe 2 -> 3'te yaratık dayanıklılığı
## BİR ANDA ~x1.8 artıyordu (Kademe 1-2'nin x0.8 kesintisi kalkıyor + %30 soğurmalı kalkan tam güçle geliyordu) ve ortalama yaratık "etkin canı"
## 23 -> 104 (x4.5) olup tek adımda oyuncunun kapasitesini aşıyordu. Kademe 1-2 BİLEREK aynı kaldı (kullanıcı kolay istedi); geçiş basamaklandı:
##  - kalkan soğurması Kademe 3'te SHIELD_PROTECTION'ın 1/SHIELD_PHASE_IN_TIERS'i, her Kademe +1/N, Kademe 7'de tam %60 (2026-10-13; eskiden %30) (bkz. regular_shield_protection),
##  - Kademe 1-2'nin x0.8 kesintisi Kademe 3-5'te EARLY_CUT_TAPER ile yumuşayarak kalkar (bkz. early_durability_cut).
## Etkin dayanıklılık çarpanı (kesinti / (1 - soğurma)): K2 0.80, K3 0.91, K4 1.02, K5 1.16, K6 1.32, K7+ 1.43 (eskiden K2 0.80 -> K3 1.43).
const SHIELD_PHASE_IN_TIERS := 5
## Aynı tablo HASAR için de geçerli (bkz. early_damage_taper): ortalama temas hasarı Kademe 2 -> 3'te de ~x1.9 sıçrıyordu (9 -> 17.5).
const EARLY_CUT_TAPER := {3: 0.85, 4: 0.90, 5: 0.95}
## Kullanıcı isteği (2026-10-06): "Kademe 3 ve sonrasının hasarını %10 düşür" - bu Kademe'den itibaren HER yaratığın (bosslar, sonsuz katlar, Final
## dahil) temas/menzilli hasarı x0.9; yaratık yetenekleri (asit, ateş topu, lazer) contact_damage'den türediği için onlar da düşer. EARLY_CUT_TAPER /
## BOSS_PACING'in ÜSTÜNE biner (bkz. tier_damage_mult). Kademe 1-2 hasarı değişmedi.
const LATE_TIER_DAMAGE_MIN_TIER := 3
const LATE_TIER_DAMAGE_MULT := 0.9
## Kullanıcı isteği (2026-10-06, hasar düşüşünün hemen ardından): "3. kademeden sonra zorluğu genel olarak %10 daha düşür" - hasara ek olarak
## yaratık DAYANIKLILIĞI (can + kalkan) da Kademe 3'ten itibaren x0.9 (bosslar, sonsuz katlar, Final dahil; saniyede öldürülmesi gereken can R de %10
## düşer). Doğuş sıklığına dokunulmadı. Boss ödülü (altın/XP) bu çarpana bölünür - ödüller değişmez. Bkz. late_durability_mult.
const LATE_TIER_DURABILITY_MULT := 0.9
## İLK BOSSLAR (kullanıcı bildirimi 2026-10-06): Kademe 3 bossu (iskelet3) etkin canı ~19.500 (Kademe 3'ün sıradan yaratığının ~190 katı, Kademe 6
## bossunun ~120, Kademe 8'in ~85 katı) ve vuruşu 62 idi; boss kapısı yüzünden o savaş kaçınılmazdı (Kademe 4 ancak boss ölünce açılır). Boss
## büyüklükleri Kademe'yle doğrusal arttığı için İLK bosslar orantısız güçlüydü. Kademe -> [can çarpanı, hasar çarpanı]; tabloda olmayan Kademe
## (12, 15, Final, sonsuz boss dalgaları) aynen kalır. Boss ödülü (altın/XP) BU çarpana bölünür - ödüller değişmez (bkz. _apply_global_buff).
const BOSS_PACING := {3: [0.6, 0.8], 6: [0.75, 0.9], 8: [0.85, 0.95]}
## DÜZELTME (kullanıcı isteği: "yaratıkların hasarını %60 arttır") - 1.05 ->
## 1.68 (1.05 * 1.6).
## Kullanıcı isteği: "tüm yaratıkların hasarını %10 azalt" - 1.68 -> 1.512 (×0.9), bosslar DAHİL (bkz.
## BOSS_DAMAGE_MULT üstündeki not).
## Kullanıcı isteği (2026-09-25): "hasarlarını %20 arttır" - 1.512 -> 1.8144 (×1.2), bosslar DAHİL. Yaratık yetenekleri
## (asit, ateş topu, lazer, dikenler) ve menzilli saldırılar da bu çarpanla büyüyen contact/ranged_damage'den türüyor.
const GLOBAL_DAMAGE_BUFF := 1.8144 ## sadece hasar için (eskiden 1.512, ondan önce 1.68, ondan önce ortak 1.3)
## Kullanıcı isteği (2026-10-10): "yaratıkların hasarı ve can kalkanı da %50 artsın" (yaratık sayısı tavanı aynı anda 250 -> 100'e indi). SIRADAN yaratıklar (elitler dahil: elit
## sıradan yaratığın katı olarak türer) için can, kalkan ve temas/menzilli hasar x1,5; _apply_global_buff'ta, tüm doğuş yolları (normal, görev, pusu, bekçi, minyon, istemci RPC) buradan
## geçer. Elle statlı bosslar (FIXED_BOSS_STATS) ve eski bosslar etkilenmez (kendi sayıları belirli).
const CREATURE_STAT_BOOST := 1.5
## Kullanıcı isteği (2026-10-11): "tüm yaratıkların hasarını %20 azalt" - TÜM yaratıkların temas/menzilli hasarı x0,8: sıradanlar + elitler + eski
## bosslar (_apply_global_buff) VE elle statlı yeni bosslar (_apply_fixed_boss_stats). Bu ikisinden türeyen yetenekler (asit, ateş topu, lazer,
## dikenler, Minotaur boynuzu, yarasa ısırığı, Banshee atılışı) kendiliğinden düşer; bossların SABİT yetenek hasarları kendi dosyalarında x0,8
## (pumpkin_boss/pumpkin_minions/wendigo_boss/banshee_boss/demon_boss, player.gd DEMON_BURN_DPS/ENEMY_BLEED_DPS). Yeraltı Canavarı ayrı: -%40
## (worm_boss_math.gd, kullanıcı ayrıca istedi; bu çarpan oraya UYGULANMAZ - uzuvların hasarı sabit).
const CREATURE_DAMAGE_CUT := 1.0 ## 2026-10-11 (sonra): x0,8 kesintisi İPTAL edildi (kullanıcı: "%20 hasar azaltmayı tüm yaratıklardan iptal edelim"); çarpan kodda kaldı, 1.0 = etkisiz

## Kullanıcı isteği (#26): "yaratıklardan çok az altın düşüyor, altın düşme
## oranını arttır." Her yaratık sahnesinin (scenes/creatures/enemy_*.tscn)
## KENDİ gold_chance/gold_min/gold_max @export değeri var (49 ayrı dosya) -
## her birini tek tek düzenlemek yerine, zaten TÜM yaratıklara tier scaling
## SONRASI uygulanan _apply_global_buff() burada da tek bir global çarpan
## ekliyor, aynı GLOBAL_DEFENSE_BUFF/GLOBAL_DAMAGE_BUFF desenindeki gibi.
## Kullanıcı isteği (yeni tur): "altın düşürme şansını %50 azalt" - bir
## önceki turda ~%80 arttırılmıştı (1.8), şimdi o çarpanın YARISINA (0.9)
## çekildi; sonuç olarak bugünkü fiili düşme şansı tam olarak %50 azalmış
## oluyor (miktar çarpanına dokunulmadı).
const GOLD_DROP_CHANCE_MULT := 0.9 ## altın düşürme İHTİMALİNİ %50 azalt (eskiden 1.8)
const GOLD_DROP_AMOUNT_MULT := 1.5 ## düşen altın MİKTARINI ~%50 arttır

## ==============================================================================
## DALGA DOĞUŞU (madde 837, kullanıcı isteği 2026-11-30: "yaratıklar devamlı değil, 30 saniyede bir dalga dalga toplu gelsin; kademe başına
## gelen yaratık sayısı bozulmasın; şimdiki sahadaki sınır kalsın")
## - Her WAVE_INTERVAL sn'de bir dalga; büyüklüğü eski sürekli akışın o süre içinde doğuracağı sayıdır (süre / _current_interval() x (1 + güç
##   ekstrası) + pusu payı). Sahada kalan yaratıklar saati geciktirmez.
## - Kademenin son dalgası yalnız kademenin kalan süresi kadar yaratık getirir (wave_window): kademe başına toplam aynı kalır.
## - Sahada yaratık tavanı (_scaled_enemy_cap) AŞILMAZ: sığmayan kısım _wave_pending'de bekler, tavanın yarısı (ya da kalanın tamamı) kadar
##   yer açılınca yeni bir küme olarak gelir; sonraki dalga gelince artan bekleyen düşer (eskiden de tavan doluyken doğuş kaybolurdu).
## - Kademe kapısı aynen: kapalıyken hiç doğmaz, açılır açılmaz yeni kademenin dalgası gelir (_open_gate).
## - Bir dalga tek karede kurulmaz (takılma + ağ seli): kuyruktan saniyede WAVE_SPAWN_PER_SECOND yaratık.
## Yalnız host / tek oyunculu. Boss, bekçi, görev dalgası ve sudan pusu bu sistemin dışında.
## ==============================================================================
const WAVE_INTERVAL := 30.0
const WAVE_CHECK_SECONDS := 0.25 ## kapı / bekleyen küme bakış aralığı (her karede yaratık sayımı yapılmasın)
const WAVE_MIN_TAIL := 10.0 ## kademe sonuna bundan az kalacaksa o süre önceki dalgaya katılır (kademe biterken minik dalga olmasın)
const WAVE_REFILL_FRACTION := 0.5
const WAVE_CLUMP_SIZE := 14 ## oyuncu başına küme sayısı = pay / bu (en çok WAVE_MAX_CLUMPS)
const WAVE_MAX_CLUMPS := 3
const WAVE_CLUMP_SPACING := 20.0 ## küme yarıçapı = bu x kök(küme büyüklüğü)
const WAVE_SPAWN_PER_SECOND := 60.0
const WAVE_MAX_SPAWNS_PER_FRAME := 4

var _spawn_timer: float = 0.0 ## sıradaki dalgaya kalan sn (araç betikleri doğuşu susturmak için 1e9 yazar)
var _wave_pending: int = 0 ## tavana sığmayıp bekleyen yaratık sayısı
var _wave_queue: Array[Dictionary] = [] ## doğmayı bekleyen dalga üyeleri (yerleri belli)
var _wave_check_accum: float = WAVE_CHECK_SECONDS ## ilk karede hemen bak
var _wave_spawn_accum: float = 0.0
var _elite_lookahead: float = 0.0 ## kademenin son dalgasında > 0: vadesi bu süre içinde dolacak elit bu dalgayla gelir (yoksa kaybolurdu)
## GEÇİCİ TEST AYARI (kullanıcı isteği: "oyunu açtığımda 1 dakikada yavaşça
## artıcak şekilde 200 düşman spawnlansın") - stres/görsel testi için. Normal
## Kademe/roster/ölçekleme mantığına HİÇ dokunmuyor (hâlâ _current_interval'ın
## çağırdığı _spawn_wave_member() üzerinden, doğru tier ile spawn ediyor),
## sadece bu pencerede spawn ARALIĞINI DEBUG_RAMP_TEST_TARGET'a
## DEBUG_RAMP_TEST_SECONDS içinde ulaşacak şekilde hızlandırıyor. KALICI bir
## oyun özelliği DEĞİL - test bitince DEBUG_RAMP_TEST_ENABLED'ı false yap.
const DEBUG_RAMP_TEST_ENABLED := false
const DEBUG_RAMP_TEST_SECONDS := 60.0
const DEBUG_RAMP_TEST_TARGET := 200
var _debug_ramp_elapsed: float = 0.0
var _network_sync_timer: float = 0.0
var _next_network_enemy_id: int = 1
## ELİT TABLOSU (madde 597, kullanıcı: "haritanın kendi 5 eliti, zayıftan güçlüye"): kademe -> elit kimliği. 2026-11-13 kullanıcı: "elitler her kademede gelsin,
## 2 kademede 1 değil" -> HER kademede 1 elit; çift kademede tablodaki, TEK kademede bir sonraki çift kademenin eliti (elite_candidates). Bu tablo ANA HARİTANIN elitleri; Aşama 2'de harita profiline (`elitler`) taşınır.
## Elit çarpanları (enemy.gd make_elite: can/kalkan x15, hasar x1,5, boy x1,5) AYNI; elit tabanı = pool_stats(kimlik, kademe, true) (P = kademe + 2).
## (Eskiden kademe başına 1 elit, 14 kimlikli ELITE_POOL + aileye göre elite_candidates idi.)
const ELITE_BY_TIER := {
	2: "iskelet3",
	4: "zombie3",
	6: "lich3",
	8: "ork3",
	10: "agac3",
}
var _boss_tiers_spawned: Dictionary = {}
var _final_spawned: bool = false

## ==============================================================================
## ZAFER + SONSUZ MOD (kullanıcı isteği 2026-10-05: "Final'in 13 bossunu yenince Hayatta Kaldın penceresi, Sonsuza Devam Et"; madde 597: Final = LAST_TIER'ın bossu).
## Hepsi HOST'ta (tek oyunculu = host) çalışır; durum NetworkManager.broadcast_victory / broadcast_endless_* ile herkese
## iletilir. Hesaplar endless_math.gd'de (tek yerde, testler de oradan okur).
##  NORMAL  -> SON kademenin (LAST_TIER) doğan bosslarının (_final_bosses) HEPSİ ölünce _check_victory -> VICTORY
##  VICTORY -> yaratıklar dağılır (dismiss_without_reward: ödül/öldürme yok), doğuş durur, zafer penceresi açık;
##             host "Sonsuza Devam Et"e basınca begin_endless -> ENDLESS
##  ENDLESS -> her tier_duration saniyede yeni KAT: yeni doğan yaratıkların istatistik kademesi LAST_TIER + kat (11, 12, ...),
##             ROSTER LAST_TIER'da kalır (TIER_ROSTER'da LAST_TIER+1.. yok, bilinmeyen kademe 1. kademeye düşerdi); her 3 katta bir boss dalgası;
##             her katta 1 elit. Kademe boss kapısı (_tier_time tutma) sonsuzda YOK.
## Kademe saati/kapısı/bildirimi (_tier_time, _check_tier_announcement) bu bloktan etkilenmez - zaferden sonra aynen donuk kalır.
## ==============================================================================
const EndlessMathScript: GDScript = preload("res://scripts/endless_math.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
enum RunPhase { NORMAL, VICTORY, ENDLESS }
var _run_phase: int = RunPhase.NORMAL
var _final_bosses: Array = [] ## Final Kademe'nin doğan boss düğümleri (host) - hepsi ölünce zafer
var _endless_start_time: float = 0.0 ## sonsuz mod başladığındaki GameManager.game_time
var _endless_layer: int = 0 ## 0 = sonsuz değil
var _endless_bosses_spawned: Dictionary = {} ## kat -> true
var _endless_elite_due: Dictionary = {} ## kat -> katın içindeki en erken elit anı (sonsuz mod başından saniye)
var _endless_elite_spawned: Dictionary = {} ## kat -> true

## ELİT YARATIK (kullanıcı isteği 2026-10-02 - kurallar enemy.gd make_elite üstünde; madde 597: yalnız ELITE_BY_TIER'daki ÇİFT kademelerde TAM 1 elit,
## boss kademesinde [LAST_TIER] elit ilk yarıda gelir, boss sonda). Kademe'nin
## ilk sıradan doğumunda o Kademe için Kademe saatinde (_tier_time) rastgele bir "vade" seçilir - ilk doğumdan
## ELITE_WINDOW_MIN..MAX x tier_duration sonra, ama Kademe bitmeden ELITE_END_MARGIN sn önceyi geçmeyecek şekilde (vade
## Kademe'nin dışına düşüp o Kademe'nin eliti hiç doğmamasın). Vadeden sonraki ilk sıradan doğum (rastgele seçilmiş
## roster yaratığı) elite dönüşür. Bosslar/görev dalgaları/debug doğumları elit olmaz. Sadece host karar verir; istemciler
## _rpc_client_spawn_creature'ın is_elite bayrağıyla öğrenir.
const ELITE_WINDOW_MIN := 0.1
const ELITE_WINDOW_MAX := 0.7
const ELITE_END_MARGIN := 10.0
var _elite_due_time: Dictionary = {} ## kademe -> elitin doğabileceği en erken Kademe saati (_tier_time)
var _elite_spawned_tiers: Dictionary = {} ## kademe -> true

## Kullanıcı isteği: "en yaygın/en sağlıklı ne ise onu yap" - gerçek zamanlı
## çok oyunculu oyunların standart tekniği "ilgi alanı" (area of interest):
## bir oyuncuya sadece YAKININDAKİ varlıkların tam durumu gönderilir, haritanın
## öbür ucundaki bir yaratık her karede aynı ayrıntıyla herkese YAYINLANMAZ.
## Eskiden TEK bir enemy_states paketi TÜM yaratıkları içerip TEK bir
## .rpc() ile HERKESE broadcast ediliyordu - relay'in bağlantı BAŞINA byte
## bütçesi tam olarak burada zorlanıyordu (bkz. network_manager.gd dosya başı
## notu). Artık host, HER katılımcı için AYRI bir paket hazırlıyor: o
## katılımcının oyuncusuna YAKIN yaratıklar HER tikte, UZAK yaratıklar ise
## çok daha SEYREK (ENEMY_SYNC_FAR_TIER_SKIP tikte bir) gönderiliyor - uzaktaki
## bir yaratığın konumu zaten o oyuncunun ekranında görünmüyor, sık senkronize
## etmeye gerek yok. GÜVENLİK: bir yaratık TAM BU TİKTE öldüyse, mesafeden
## bağımsız HER ZAMAN dahil edilir - yoksa uzaktaki bir yaratık öldüğünü hiç
## öğrenmeyip ekranda "hayalet" gibi donuk kalabilirdi (bkz. _last_dead_sent).
const ENEMY_SYNC_NEAR_RADIUS := 1600.0
const ENEMY_SYNC_NEAR_RADIUS_SQ := ENEMY_SYNC_NEAR_RADIUS * ENEMY_SYNC_NEAR_RADIUS
const ENEMY_SYNC_FAR_TIER_SKIP := 4 ## uzak yaratıklar ~4 tikte bir (≈0.6sn)
## Tek _sync_enemy_positions paketindeki en fazla yaratık: ikili biçimde (bkz. enemy_sync_codec.gd) yaratık başına 22-26 bayt ->
## 40 yaratık ~1040 bayt, Epic P2P paket sınırına (bkz. scripts/net/fragment_peer.gd) bölünmeden sığar.
const EnemySyncCodecScript := preload("res://scripts/enemy_sync_codec.gd")
const ENEMY_SYNC_BATCH := EnemySyncCodecScript.BATCH
var _enemy_sync_tick: int = 0 ## host: tur sayacı (paketlerle gider, istemci eski turu atar)
var _enemy_sync_last_tick: int = -1 ## istemci: son uygulanan tur
var _handover_timer: float = 0.0 ## host: devir paketi yayın sayacı (bkz. export_handover)
var _far_tier_tick: int = 0
var _last_dead_sent: Dictionary = {} ## network_enemy_id -> bool
## Madde 419 (ağ gecikmesi; host yükleme hattı): değişmeyen can/kalkan her turda yollanmaz (kayıt 22 -> 14 bayt, bkz. enemy_sync_codec
## FLAG_NO_HP). Peer başına son gönderilen değer: değişince bu tur + HP_REPEAT_TICKS tur daha (güvenilmez kanal: 4 paketin hepsinin
## kaybolma olasılığı %5 kayıpta ~1/160000), değişmese de HP_REFRESH_TICKS turda bir (geri katılan / tutarlılık). İstemcide can/kalkan
## yalnız ağdan geldiği için sonuç aynı; yalnız değişmeyen veri tekrar gönderilmez.
const HP_REPEAT_TICKS := 3
const HP_REFRESH_TICKS := 16 ## ~2,4 sn (yakın yaratık turu 0,15 sn)
var _hp_sent: Dictionary = {} ## host: peer -> {net_id: [can, kalkan, kalan tekrar, yenilemeden beri tur]}
## Ölçüm (net_probe): gönderilen yaratık kaydı / can-kalkansız kayıt sayısı.
var net_enemy_records: int = 0
var net_enemy_records_no_hp: int = 0


var _test_map: bool = false ## TEST HARİTASI (madde 731): _ready'de MapProfiles.is_test_map()


func _ready() -> void:
	add_to_group("enemy_spawner") ## yönetmenler (underground_boss.gd) uzuv doğurmak için bulur
	_test_map = MapProfilesScript.is_test_map() ## TEST HARİTASI (madde 731): kendiliğinden doğuş / boss / kademe duyurusu yok, yalnız debug doğurur
	NetworkManager.became_host.connect(_on_became_host)
	NetworkManager.peer_needs_game_catchup.connect(_on_peer_needs_game_catchup)
	## HOST DEVRİ (bkz. network_manager.gd "HOST DEVRİ" bloğu): bu Main yeni host olan oyuncunun yeniden kurduğu koşu. Eski host'un son
	## yayınladığı devir paketi varsa gizli sayaçlar oradan, yoksa (host ilk saniyelerde düştü) oyun saatinden tahminle kurulur.
	var migrated: Dictionary = NetworkManager.peek_migration_handover()
	if not migrated.is_empty() and NetworkManager.is_host:
		var saved: Dictionary = migrated.get("spawner", {})
		if saved.is_empty():
			_on_became_host.call_deferred()
		else:
			import_handover(saved)
	## Yaratıkların duvar dolanma yol ızgarası (bkz. enemy_pathing.gd) ilk duvar
	## karşılaşmasında değil, harita yüklenirken kurulsun - ilk kurulum ~onlarca ms.
	call_deferred("_prepare_enemy_pathing")


func _prepare_enemy_pathing() -> void:
	## Sadece harita sahnede VARKEN: GameManager.get_forest_layer() harita yokken bir kez
	## "arandı" diye işaretlenip oturum boyunca bir daha aramayı bırakıyor (bkz. game_manager.gd
	## _find_terrain_layers) - ana menüde çağırıp bunu zehirlememek için.
	var scene: Node = get_tree().current_scene
	if scene == null or scene.get_node_or_null("Harita") == null:
		return
	EnemyPathingScript.prepare()


## Kullanıcı isteği: "oyundan çıkmış biri ... oyundaki son haliyle oyuna
## katılmalı" - host, hâlâ hayatta olan TÜM yaratıkları (_rpc_client_spawn_
## creature ile - normal spawn broadcast'iyle AYNI fonksiyon, sadece burada
## SADECE geç katılan bu peer'e hedefli) yeniden "doğuruyor" ki o oyuncu
## boş bir savaş alanı görmesin. Can/kalkan oranı ilk anda tam olmayabilir
## (apply_boss_stats/apply_tier_scaling tazeden hesaplar) ama bir sonraki
## _sync_enemy_positions turunda (≤0.2sn) gerçek değerlere düzelir.
## HOST DEVRİ: yeni host'un bilmesi gereken HOST'A ÖZEL sayaçlar (istemciler bunları göremez). Host bunu ~2 sn'de bir herkese yayınlar
## (NetworkManager.publish_host_handover). Yaratıklar/drop'lar devirde taze kurulduğu için YAŞAYAN boss/elit kademeleri "doğdu" sayılmaz:
## yeni host onları tetik zamanı geçmiş olduğundan hemen yeniden doğurur (can sıfırlanır ama boss atlanmaz).
func export_handover() -> Dictionary:
	var done_boss_tiers: Array = []
	for t in _boss_tiers_spawned.keys():
		if not _tier_boss_alive(int(t)):
			done_boss_tiers.append(int(t))
	var done_elite_tiers: Array = []
	var living_elite_tiers: Dictionary = {}
	for enemy: Node in get_tree().get_nodes_in_group("elite_enemies"):
		if is_instance_valid(enemy) and enemy.get("is_dead") != true:
			living_elite_tiers[int(enemy.get_meta("spawn_tier", enemy.get("_current_tier")))] = true
	for t in _elite_spawned_tiers.keys():
		if not living_elite_tiers.has(int(t)):
			done_elite_tiers.append(int(t))
	return {"boss_tiers": done_boss_tiers, "elite_tiers": done_elite_tiers, "final_spawned": _final_spawned,
		"run_phase": _run_phase, "held_total": _held_total, "spawn_tier": _spawn_tier, "announced_tier": _announced_tier,
		"endless_start": _endless_start_time, "endless_layer": _endless_layer, "endless_bosses": _endless_bosses_spawned.keys(),
		"endless_elite": _endless_elite_spawned.keys()}


## export_handover'ın tersi (yeni host'un Main'inde, oyun saati geri yüklendikten SONRA). SON boss: koşu zaferden önceyse bosslar yeni Main'de yok
## -> son boss yeniden doğar (_final_spawned false, `boss_tiers`'a yalnız ölüler girer); zaferden sonraysa (VICTORY/ENDLESS) bayrak kalır.
func import_handover(d: Dictionary) -> void:
	for t in d.get("boss_tiers", []):
		_boss_tiers_spawned[int(t)] = true
	for t in d.get("elite_tiers", []):
		_elite_spawned_tiers[int(t)] = true
	_run_phase = int(d.get("run_phase", RunPhase.NORMAL))
	_final_spawned = bool(d.get("final_spawned", false)) and _run_phase != RunPhase.NORMAL
	_held_total = float(d.get("held_total", 0.0))
	## (Varsayılan değerleri .get'in içinde hesaplama: _current_tier() -> _tier_time() _held_total'ı game_time'a göre sıfırlayabilir.)
	_spawn_tier = maxi(1, int(d["spawn_tier"])) if d.has("spawn_tier") else _current_tier()
	_announced_tier = maxi(1, int(d["announced_tier"])) if d.has("announced_tier") else _spawn_tier
	_endless_start_time = float(d.get("endless_start", 0.0))
	_endless_layer = int(d.get("endless_layer", 0))
	for k in d.get("endless_bosses", []):
		_endless_bosses_spawned[int(k)] = true
	for k in d.get("endless_elite", []):
		_endless_elite_spawned[int(k)] = true
	if _run_phase == RunPhase.VICTORY:
		_reopen_victory_window.call_deferred()


## Zafer penceresi açıkken host düştüyse yeni host'un penceresi de açılsın ("Sonsuza Devam Et" kararı host'ta).
func _reopen_victory_window() -> void:
	NetworkManager.victory_reached.emit(GameManager.game_time)


func _on_peer_needs_game_catchup(peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.get("is_dead") == true:
			continue
		var net_id: int = int(enemy.get_meta("network_enemy_id", 0))
		var creature_id: String = str(enemy.get_meta("creature_id", ""))
		if net_id <= 0 or creature_id == "":
			continue
		var is_boss_enemy: bool = enemy.is_in_group("boss")
		var enemy_tier: int = int(enemy.get("_current_tier")) if "_current_tier" in enemy else 1
		_rpc_client_spawn_creature.rpc_id(peer_id, creature_id, enemy.global_position, enemy_tier, is_boss_enemy, net_id, false,
				enemy.get("is_elite") == true, int(enemy.get_meta("mp_player_count", 0)))
		## ÇOK OYUNCULU DÜZELTME (2026-09-24 senkron analizi): istemci maks can/kalkanı kendisi hesaplıyor, ama sonradan
		## katılan oyuncu için bu hesap ŞİMDİKİ oyun saati (Kademe 3+ zamanla artan can) ve ŞİMDİKİ oyuncu sayısıyla
		## yapılıyor - eski yaratıkların barı dolu can'da bile boş görünüyordu. Host'un gerçek değerleri + görünmez hayalet
		## durumu ayrıca gönderilir (aynı düğümden reliable RPC'ler sırayla varır).
		_rpc_client_catchup_enemy_state.rpc_id(peer_id, net_id, float(enemy.max_health), float(enemy.item_shield_max),
				enemy.get("is_ability_invisible") == true)
		if enemy.has_method("send_catchup_to_peer"):
			enemy.send_catchup_to_peer(peer_id) ## uzuvun türü + görünen pozu (worm_limb.gd)
	## Koşunun evresi (zafer penceresi açık mı / sonsuz kat kaç / en yüksek kademe) - bkz. NetworkManager.sync_run_phase_state.
	NetworkManager.sync_run_phase_state.rpc_id(peer_id, _run_phase != RunPhase.NORMAL, _run_phase == RunPhase.ENDLESS,
			_endless_layer, _announced_tier)


## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu - host migrasyonu):
## eski host ayrılıp bu peer host olduğunda _next_network_enemy_id/
## _boss_tiers_spawned/_final_spawned hâlâ İLK değerlerindeydi (bu instance
## şimdiye kadar hiç host olmadığı için _process()'teki "sadece host"
## kapısından hiç geçmemişti) - bu da (a) zaten geçmişte kalmış boss/final
## Kademelerin sahnedeki mevcut bosslarla ÇAKIŞARAK yeniden doğmasına ve
## (b) yeni doğan düşmanların network_enemy_id'sinin hâlâ hayattaki eski
## düşmanlarla çakışıp request_enemy_damage/_sync_enemy_positions'ın yanlış
## düşmanı hedeflemesine yol açıyordu. Artık host olunca sayaçlar sahnenin
## GÜNCEL durumundan (hayattaki düşmanlar + geçen oyun süresi) yeniden
## tohumlanıyor.
func _on_became_host() -> void:
	var max_enemy_id: int = 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_meta("network_enemy_id"):
			max_enemy_id = max(max_enemy_id, int(enemy.get_meta("network_enemy_id")))
	_next_network_enemy_id = max_enemy_id + 1

	## Tetiklenme zamanı zaten geride kalmış boss/final Kademeleri "doğdu" say
	## - aksi halde hepsi art arda (ve muhtemelen hâlâ hayatta olan bosslarla
	## çakışarak) yeniden doğardı. Zamanı henüz gelmemiş olanlara dokunulmuyor,
	## normal akışta kendi zamanında doğarlar.
	var t: float = _tier_time() ## madde 868: tetik zamanları kademe saatinde (hızlı ilk kademelerde game_time geride kalır -> boss iki kez doğardı)
	_announced_tier = mini(1 + int(t / tier_duration), LAST_TIER) ## yeni host geçmiş Kademeleri yeniden duyurmasın
	_spawn_tier = _current_tier() ## kapı (bkz. KADEME KAPISI): yeni host'ta eski kademenin sayımı yok, kademe başlamış sayılır
	for tier in _active_boss_tiers().keys():
		var trigger_time: float = (tier - 1) * tier_duration + tier_duration * boss_trigger_fraction
		if t >= trigger_time:
			if int(tier) == LAST_TIER and not (GameManager.victory_reached or GameManager.endless_active):
				## SON boss (ölümü zafer): doğmuş sayılması için yaşayan düğümlerinin bulunması şart (zafer _final_bosses'a bakar). Yaşayan yoksa
				## ve zafer de gelmediyse yeniden doğurulur (tetik zamanı geçtiği için hemen).
				var living: Array = _living_bosses_of(_active_boss_tiers()[tier])
				if not living.is_empty():
					_boss_tiers_spawned[tier] = true
					_final_spawned = true
					_final_bosses = living
					_tier_bosses[tier] = living
				continue
			_boss_tiers_spawned[tier] = true
	## Elit: hâlâ yaşayan elitlerin kademeleri "doğdu" sayılır (yeni host aynı kademede ikinci bir elit doğurmasın).
	for enemy: Node in get_tree().get_nodes_in_group("elite_enemies"):
		if is_instance_valid(enemy):
			_elite_spawned_tiers[int(enemy.get_meta("spawn_tier", enemy.get("_current_tier")))] = true


func _process(delta: float) -> void:
	## PERF DÜZELTMESİ (bkz. enemy.gd _queue_drop_spawn/drain_drop_spawn_queue
	## üstündeki DÜZELTME notu): ölüm-kaynaklı drop spawn kuyruğu burada,
	## enemy_spawner.gd'nin _process'inde boşaltılıyor - aşağıdaki erken
	## return'lerden (game_over/indoor/host) ÖNCE, çünkü bu node (Enemy'nin
	## aksine) sahnede hep var; son yaratık ölse ya da tüm oyuncular eve
	## girse bile kuyruk burada tıkanmadan boşalmaya devam eder.
	Enemy.drain_drop_spawn_queue()

	if GameManager.is_game_over:
		return
	## Açılış (madde 313, house_intro.gd): yaratıklar adaya henüz varmadı - doğuş ve "KADEME I" duyurusu geri sayım bitince.
	if GameManager.invasion_pending:
		return

	## Kademe bildirimi: spawn kapılarından (içerideyken spawn durur) ÖNCE - Kademe saati oyuncular evdeyken de akar.
	## TEST HARİTASI (madde 731): kademe duyurusu / zafer / sonsuz kat yok (kademe debug menüsünde elle seçilir); aşağıdaki ağ eşitlemesi SÜRER.
	if (not NetworkManager.is_multiplayer_active or NetworkManager.is_host) and not _test_map:
		_check_tier_announcement()
		## Zafer/sonsuz kat da aynı sebeple (oyuncular evdeyken de saat akar, bkz. ZAFER + SONSUZ MOD bloğu) spawn kapılarından önce.
		_check_victory()
		_process_endless()

	## Kullanıcı isteği: "içerideyken yaratıklar içeri saldıramamalı" - enemy.gd
	## zaten ev içindeki oyuncuyu hiç hedeflemiyor, ama burada spawn'ın da
	## durdurulması gerekiyor: yeni yaratıklar canlı bir oyuncunun GÜNCEL
	## konumuna göre (bkz. _find_any_living_player_position) belirir - eğer
	## TÜM canlı oyuncular ev içindeyse (dışarıda kimse yoksa) spawn tamamen
	## duruyor; ama çok oyunculuda başka bir oyuncu hâlâ dışarıdaysa onun
	## için spawn NORMAL devam ediyor (bkz. _any_living_player_outdoors).
	if not _any_living_player_outdoors():
		return

	# In multiplayer, only the host manages enemy spawning and triggers
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return

	if NetworkManager.is_multiplayer_active:
		_network_sync_timer += delta
		## Relay her bağlantıya saniyelik mesaj/byte bütçesi uyguluyor ve bunu
		## aşan "sel" durumunda bağlantıyı KAPATIYOR (bkz. NetworkManager.gd
		## dosya başı notu). Çok sayıda düşman varken (yoğun aksiyon) bu tek
		## paket zaten büyük olduğu için eskiden 0.10sn'de bir (10/sn)
		## gönderiliyordu - 0.15sn'ye (~6.7/sn) çekilerek bant genişliği
		## kullanımı azaltıldı, pozisyon senkronizasyonu hâlâ akıcı kalır.
		if _network_sync_timer >= 0.15:
			_network_sync_timer = 0.0
			_far_tier_tick += 1
			_broadcast_enemy_states_with_interest_management()
			## Host devri için gizli sayaçlar ~2 sn'de bir herkese (bkz. export_handover)
			_handover_timer += 0.15
			if _handover_timer >= 2.0:
				_handover_timer = 0.0
				NetworkManager.publish_host_handover({"spawner": export_handover()})
			# Sync game time so clients use the same difficulty scaling as host.
			NetworkManager.sync_game_time.rpc(GameManager.game_time)

	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		_debug_ramp_elapsed += delta

	## Debug modu (kullanıcı isteği: "düşman spawnlarını aktif/kapalı" - bkz. GameManager.
	## debug_enemy_spawns_enabled notu) - bu satırdan yukarısı zaten host-authoritative kapının
	## İÇİNDE (bkz. fonksiyon başındaki "sadece host" erken dönüşü), o yüzden host kapatınca
	## herkes için gerçekten kapanmış olur.
	## TEST HARİTASI (madde 731, kullanıcı: "hiçbir yaratık doğmayacak"): debug menüsünün "Yaratık spawnları" anahtarı da açamaz - yalnız debug_spawn_creature.
	if GameManager.debug_enemy_spawns_enabled and _run_phase != RunPhase.VICTORY and not _test_map: ## zafer penceresi açıkken doğuş durur
		_process_waves(delta)
		_process_water_ambush(delta) ## Kara Bataklık sudan pusu (yalnız bataklik_tehlike profilinde; bkz. _spawn_regular_at altı)

		## Boss/Final/sonsuz boss dalgası tetikleri çeyrek saniyede bir bakılır: kapı kapalıyken (en çok GATE_MAX_WAIT_MSEC) bunlar
		## _resolve_spawn_tier -> _older_tier_survivor_count ile "enemies" grubunu tarıyordu ve her karede çalışıyordu (CLAUDE.md
		## #9b). Tetikler saniye mertebesinde zaman eşikleri - 0.25 sn gecikme fark edilmez. İlk karede hemen çalışır.
		_gate_check_accum += delta
		if _gate_check_accum >= GATE_CHECK_SECONDS:
			_gate_check_accum = 0.0
			_check_boss_tiers()
			_check_auto_endless()
			_check_endless_boss_wave()


## Her gerçek uzak katılımcı için AYRI bir yaratık-durumu paketi hazırlar
## (bkz. yukarıdaki "ilgi alanı" notu). Host'un KENDİSİ için hiçbir şey
## göndermez - host'un kendi yaratık node'ları zaten yetkili/gerçek veri.
func _broadcast_enemy_states_with_interest_management() -> void:
	var all_enemies: Array = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_meta("network_enemy_id"):
			all_enemies.append(enemy)
	if all_enemies.is_empty():
		return

	var main_node: Node = get_tree().current_scene
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var is_far_tick: bool = (_far_tier_tick % ENEMY_SYNC_FAR_TIER_SKIP) == 0
	_enemy_sync_tick = (_enemy_sync_tick + 1) & 0xFFFF

	## Sadece oyunda VE Main'i hazır peer'lere (bkz. NetworkManager.game_ready_peers): yüklemedeki geri katılana / lobideki yabancıya yağmasın.
	for pid in NetworkManager.game_ready_peers():
		var peer_id: int = int(pid)
		if peer_id == local_id or peer_id <= 0:
			continue
		var target_pos: Vector2 = Vector2.ZERO
		var has_target_pos: bool = false
		if main_node and main_node.has_method("_get_remote_player"):
			var rp: Node = main_node._get_remote_player(peer_id)
			if rp and is_instance_valid(rp):
				target_pos = rp.global_position
				has_target_pos = true

		var states: Array = []
		var hp_sent: Dictionary = _hp_sent.get(peer_id, {})
		_hp_sent[peer_id] = hp_sent
		for enemy in all_enemies:
			var net_id: int = int(enemy.get_meta("network_enemy_id"))
			var is_dead_now: bool = enemy.get("is_dead") == true
			## Bu tikte YENİ ölmüşse (bkz. _last_dead_sent) mesafeden bağımsız
			## HER ZAMAN dahil et - "hayalet yaratık" riskini tamamen kapatır.
			var just_died: bool = is_dead_now and not _last_dead_sent.get(net_id, false)
			if has_target_pos and not just_died:
				var dist_sq: float = enemy.global_position.distance_squared_to(target_pos)
				var is_near: bool = dist_sq <= ENEMY_SYNC_NEAR_RADIUS_SQ
				if not is_near and not is_far_tick:
					continue
			var hp_now: float = float(enemy.get("health"))
			var shield_now: float = float(enemy.shield_now() if enemy.has_method("shield_now") else enemy.get("item_shield_hp")) ## uyuyan (bkz. enemy.gd UYKU) yaratığın kalkan yenilenmesi işlenmiş değer
			states.append([
				net_id,
				enemy.global_position,
				is_dead_now,
				hp_now,
				shield_now,
				enemy.get("is_raging") == true,
				int(enemy.get("chill_stacks") if "chill_stacks" in enemy else 0),
				## Korsan'ın öldürme-özel altın pasifi (bkz. enemy.gd
				## last_attacker_peer_id) host olmayan istemcilere de ulaşsın diye.
				int(enemy.get("last_attacker_peer_id") if "last_attacker_peer_id" in enemy else 0),
				not hp_must_send(hp_sent, net_id, hp_now, shield_now), ## madde 419: değişmeyen can/kalkan atlanır
			])
		## Küçük paketler halinde gönder (2026-10-02, Epic internet odası): 100+ yaratık tek pakette ~10 KB ediyordu; Epic
		## P2P bunu ~10 parçaya bölmek zorunda ve "güvenilmez" pakette TEK parça kaybı tüm turu düşürüyordu. Her paket kendi
		## başına işlenir (kayıp sadece o grubu etkiler); LAN'da da aynı şekilde daha dayanıklı. Madde 419: bayta göre bölünür
		## (can/kalkansız kayıtlar küçük - pakete daha çok sığar, paket başı ek yük azalır).
		for chunk: Array in EnemySyncCodecScript.split_by_bytes(states):
			_sync_enemy_positions.rpc_id(peer_id, _enemy_sync_tick, EnemySyncCodecScript.encode(_enemy_sync_tick, chunk))
		net_enemy_records += states.size()
		for st: Array in states:
			if st[8] == true:
				net_enemy_records_no_hp += 1

	## BAKIM (kullanıcı bildirimi: "oyun ~4-5 dakikada bir donuyor" araştırması
	## sırasında fark edildi - kesin donma nedeni DEĞİL, ama bir sızıntıydı):
	## bir düşman queue_free() ile sahneden tamamen kalkınca "enemies"
	## grubundan da düşer ve bir daha ASLA bu döngüye girmez, yani
	## _last_dead_sent'teki kaydı SONSUZA KADAR orada kalırdı - uzun bir
	## oturumda (özellikle yüksek düşman sayımı olan geç oyun) yavaşça
	## büyüyen, hiç temizlenmeyen bir sözlük. Artık her yayın turunda SADECE
	## halen var olan düşmanların kayıtları tutulup geri kalanı atılıyor.
	var _next_last_dead_sent: Dictionary = {}
	for enemy in all_enemies:
		var net_id: int = int(enemy.get_meta("network_enemy_id"))
		_next_last_dead_sent[net_id] = enemy.get("is_dead") == true
	_last_dead_sent = _next_last_dead_sent
	## Can/kalkan önbelleği (madde 419): ayrılan peer'ler ve sahneden kalkan yaratıklar düşer (her 16 turda bir yeter).
	if (_enemy_sync_tick % HP_REFRESH_TICKS) == 0:
		var ready_peers: Array = NetworkManager.game_ready_peers()
		for pid in _hp_sent.keys():
			if not ready_peers.has(pid):
				_hp_sent.erase(pid)
				continue
			var d: Dictionary = _hp_sent[pid]
			for nid in d.keys():
				if not _last_dead_sent.has(nid):
					d.erase(nid)


## Madde 419: bu peer'e bu turda can/kalkan yazılmalı mı? (bkz. HP_REPEAT_TICKS notu) - kayıt sadece yaratık pakete girdiğinde çağrılır;
## sayaçlar "bu peer'e gönderilen tur" sayar (uzak yaratık 4 turda bir girer - yenilemesi de ona göre seyrek).
static func hp_must_send(sent: Dictionary, net_id: int, hp: float, shield: float) -> bool:
	var r: Array = sent.get(net_id, [])
	if r.is_empty():
		sent[net_id] = [hp, shield, HP_REPEAT_TICKS, 0]
		return true
	if float(r[0]) != hp or float(r[1]) != shield:
		r[0] = hp
		r[1] = shield
		r[2] = HP_REPEAT_TICKS
		r[3] = 0
		return true
	if int(r[2]) > 0:
		r[2] = int(r[2]) - 1
		r[3] = 0
		return true
	if int(r[3]) + 1 >= HP_REFRESH_TICKS:
		r[3] = 0
		return true
	r[3] = int(r[3]) + 1
	return false


## Which Kademe (1-LAST_TIER) the run is currently in, based on elapsed game_time.
## Clamped at LAST_TIER so TIER_ROSTER lookups stay valid (son kademenin rosteri, son boss doğduktan / zaferden sonra da sıradan yaratık vermeye devam eder).
func _current_tier() -> int:
	var tier: int = 1 + int(_tier_time() / tier_duration)
	return clamp(tier, 1, LAST_TIER)


## Kademe bildirimi (kullanıcı isteği 2026-10-04): Kademe saati (boss kapısı dahil - _tier_time) yeni bir Kademe'ye geçince
## host numarayı herkese yayar (NetworkManager.broadcast_creature_tier_reached -> main.gd toast). LAST_TIER'dan sonra bildirim yok
## (sonsuz mod katları kendi bildirimiyle gelir, broadcast_endless_layer).
## KULLANICI İSTEĞİ (2026-10-05): "kademe atlamaları önceki kademenin yaratıkları tamamen öldüğünde başlamalı" - bir Kademe artık
## SAAT dolunca değil, KAPI açılınca (önceki kademenin yaratıkları ölünce, bkz. KADEME KAPISI bloğu) başlar: bildirim, yeni roster,
## o kademenin bossu ve Final hep kapıya bağlı. Saat (_tier_time) yine akar; sadece "başlama" bekler.
var _announced_tier: int = 1
var _announce_poll_msec: int = 0
const ANNOUNCE_POLL_MSEC := 250 ## kapı beklerken ölü sayımı en çok bu aralıkla yenilenir (her karede yaratık taramasın)
const GATE_CHECK_SECONDS := 0.25 ## _process'te boss/Final/sonsuz boss dalgası tetiklerinin bakış aralığı (bkz. _process)
var _gate_check_accum: float = GATE_CHECK_SECONDS ## ilk karede hemen bak


func _check_tier_announcement() -> void:
	var time_tier: int = mini(1 + int(_tier_time() / tier_duration), LAST_TIER) ## LAST_TIER'dan sonra "Kademe XI" bildirimi yok
	if time_tier < _announced_tier: ## yeni oyun: saat sıfırlandı
		_announced_tier = time_tier
		_spawn_tier = mini(_spawn_tier, _current_tier())
		_gate_wait_started_msec = 0
		return
	var now_msec: int = Time.get_ticks_msec()
	if _gate_wait_started_msec != 0 and now_msec - _announce_poll_msec < ANNOUNCE_POLL_MSEC:
		return
	_announce_poll_msec = now_msec
	_resolve_spawn_tier() ## kapı açıksa _spawn_tier zaman kademesine yetişir
	_gate_rush_tick()
	_boss_hold_rescue_tick()
	var started: int = _spawn_tier
	if started > _announced_tier:
		_announced_tier = started
		NetworkManager.broadcast_creature_tier_reached.rpc(started)


## ==============================================================================
## KADEME BOSS KAPISI (kullanıcı isteği: "mevcut kademenin boss'unu öldürmeden diğer kademeye atlanmamalı")
## Kademe (roster, ölçekleme, sonraki bossların ve Final Kademe'nin tetik zamanı) artık ham game_time'a değil,
## _tier_time()'a bağlı: game_time ile birlikte akar AMA bir kademenin (NEW_BOSS_TIERS) boss'u/bosslarından biri
## HÂLÂ SAĞKEN o kademenin bitiş sınırında (kademe N için N * tier_duration) DURUR - boss(lar) ölene kadar
## kademe N'de kalınır (yeni kademenin yaratıkları, sonraki kademenin bossu, Final gelmez), ölünce saat kaldığı
## yerden devam eder (kademe atlamaz, birden fazla kademe birden atlanmaz). Boss sınırdan ÖNCE öldürülürse
## hiçbir şey değişmez. Boss hiç doğmadıysa (ör. spawn anında canlı oyuncu çapası yoktu) tutulacak boss da yok,
## kapı açık kalır (oyun kilitlenmez). Oyun süresi/zorluk ramp'i (game_time) etkilenmez, sadece Kademe saati.
## ==============================================================================
const TIER_HOLD_EPSILON := 0.001
var _tier_bosses: Dictionary = {} ## kademe -> o kademenin doğan boss node'ları
var _held_total: float = 0.0 ## Kademe saatinin bosslar yüzünden geride tutulduğu toplam süre (sn)


func _tier_boss_alive(tier: int) -> bool:
	for b in _tier_bosses.get(tier, []):
		if is_instance_valid(b) and b.get("is_dead") != true:
			return true
	return false


## HIZLI İLK KADEMELER (madde 868, ada denge planı 2026-12-01; kayıtlar: K1-K4'te kademe başına alınan hasar 100-700 = "sıkıcı"):
## GameManager.fast_early_tiers açıkken ilk EARLY_FAST_TIERS kademe gerçekte EARLY_FAST_TIER_SEC sürer - kademe SAATİ o süre boyunca
## tier_duration / EARLY_FAST_TIER_SEC kat hızlı akar, sonra yine 1:1 (K5 başı = 4 x 110 = 440. sn, eskiden 600). Bütün kademe hesabı
## (roster, tavan, elit, dalga penceresi, boss tetiği) kademe saatinde kaldığı için kademe başına yaratık/XP aynı, yalnız zamana sıkışır;
## dalga aralığı da aynı oranda kısalır (_tier_clock_rate). Boss kademeleri (5, 10) hızlı bölgenin DIŞINDA olmalı (tutma hesabı 1:1 varsayar).
const EARLY_FAST_TIERS := 4
const EARLY_FAST_TIER_SEC := 110.0


static func tier_clock_from_raw(raw: float, tier_dur: float, fast: bool) -> float:
	if not fast or tier_dur <= EARLY_FAST_TIER_SEC:
		return raw
	var fast_end: float = float(EARLY_FAST_TIERS) * EARLY_FAST_TIER_SEC
	if raw <= fast_end:
		return raw * tier_dur / EARLY_FAST_TIER_SEC
	return raw + float(EARLY_FAST_TIERS) * (tier_dur - EARLY_FAST_TIER_SEC)


## Kademe saatinin gerçek saate oranı şu an (hızlı bölgede > 1).
func _tier_clock_rate() -> float:
	if not GameManager.fast_early_tiers or tier_duration <= EARLY_FAST_TIER_SEC:
		return 1.0
	return tier_duration / EARLY_FAST_TIER_SEC if _tier_time() < float(EARLY_FAST_TIERS) * tier_duration else 1.0


## Kademe saati: game_time - bosslar yüzünden tutulan süre. Her çağrıda (ucuz: en fazla 5 kademe) sınır kontrol
## edildiği için çağıran hangi karede olursa olsun tutarlı sonuç alır.
func _tier_time() -> float:
	var raw: float = GameManager.game_time - _held_total
	if raw < 0.0: ## yeni oyun: game_time sıfırlandı
		_held_total = 0.0
		raw = GameManager.game_time
	var effective: float = tier_clock_from_raw(raw, tier_duration, GameManager.fast_early_tiers)
	for tier in _tier_bosses.keys():
		if not _tier_boss_alive(int(tier)):
			continue
		var boundary: float = float(tier) * tier_duration - TIER_HOLD_EPSILON
		if effective > boundary:
			_held_total += effective - boundary
			effective = boundary
	return effective


## Kademe şu an sağ bir boss yüzünden bekletiliyor mu (HUD/test için).
func is_tier_held_by_boss() -> bool:
	var effective: float = _tier_time()
	for tier in _tier_bosses.keys():
		if _tier_boss_alive(int(tier)) and effective >= float(tier) * tier_duration - TIER_HOLD_EPSILON * 2.0:
			return true
	return false


func _player_count() -> int:
	return NetworkManager.game_player_count()


## DÜZELTME (kullanıcı bildirimi: "Yaratıklar ilk tierlarda çok gereksiz
## kalabalık geliyor kalabalıklaşma olayı ilerleyen tierlarda artsın") - eski
## tavan (max_concurrent_enemies + oyuncu başı ekstra) Kademe 1'den itibaren
## SABİTTİ, yani ilk dakikalarda bile ekran 150 yaratığa kadar dolabiliyordu.
## Artık bu tavan Kademe 1'de TIER_1_CAP_SCALE oranına sıkışıyor ve Kademe
## 15'e kadar doğrusal olarak tam tavana çıkıyor - kalabalıklaşma artık
## erken değil, geç oyunda hissediliyor.
## SONRAKİ TUR (kullanıcı bildirimi 2026-09-24: "Yaratıklar çok hızlı artıyor daha yavaş zorlanmalı oyun") -
## 0.35 -> 0.25 (solo oyun başında 70 -> 50 yaratık) VE tavan artık Kademe sınırlarında basamak basamak
## zıplamıyor: Kademe saatine (_tier_time, boss kapısında durur) göre SÜREKLİ büyüyor, Kademe 15'in başında
## (14 x tier_duration) tam tavana ulaşıyor. Nihai tavan (max_concurrent_enemies) değişmedi.
## 2026-11-15: eğri hâlâ 15 kademelik oyuna göre (CROWD_FULL_TIER_SPANS = 14); oyun 10 kademeye inince (rev 151) tavan K10'un başında %73'te,
## K8'de %63'te kalıyor (5 oyuncu: 300 yerine en çok ~220 yaratık). Bunu 10 kademeye göre düzeltmek denendi ve AYNI GÜN GERİ ALINDI
## (kullanıcı: "yaratık sayısını çok arttırmak istemiyorum, onun yerine dayanıklılıklarını arttırsak") - eğri BİLEREK eski hâlinde,
## zorluk yerine kademeyle artan dayanıklılıktan gelir (bkz. tier_toughness_mult). Sayıyı artırma.
const TIER_1_CAP_SCALE := 0.25
const CROWD_FULL_TIER_SPANS := 14.0 ## tavanın tam dolduğu kademe saati = bu x tier_duration (Kademe 15'in başı)

func _tier_crowding_scale() -> float:
	return crowding_scale_at(_tier_time(), tier_duration)


## Saf işlev (testli): kademe saatine göre tavan oranı, TIER_1_CAP_SCALE -> 1,0.
static func crowding_scale_at(tier_time: float, tier_dur: float) -> float:
	var progress: float = clampf(tier_time / (CROWD_FULL_TIER_SPANS * maxf(tier_dur, 0.001)), 0.0, 1.0)
	return lerp(TIER_1_CAP_SCALE, 1.0, progress)

## Tavan sayımı: kenar bekçileri (guard_camps.gd, "guards" grubu) ve boss minyonları ("summons") sayılmaz - 60+ bekçi sıradan doğuşu tavanda kilitlerdi.
func _regular_enemy_count() -> int:
	## "mission_copies": görev kopyaları + görev hedefleri (yuva, kristal, kaçan hazine; madde 496) "enemies" grubunda ama yaratık değil - tavanı yemesin.
	return get_tree().get_nodes_in_group("enemies").size() - get_tree().get_nodes_in_group("guards").size() - get_tree().get_nodes_in_group("summons").size() \
			- get_tree().get_nodes_in_group("mission_copies").size()


func _scaled_enemy_cap() -> int:
	## bkz. DEBUG_RAMP_TEST_ENABLED üstündeki GEÇİCİ TEST notu - Kademe 1'in
	## kasıtlı TIER_1_CAP_SCALE (0.35) kısıtlaması olmasa 200 hedefine hiç
	## ulaşılamazdı (Kademe 1 süresi 100sn, test penceresi 60sn - tier hiç
	## ilerlemeden 200'e çıkmak isteniyor). Test penceresinde bu kısıtlama
	## BİLEREK atlanıyor, kalıcı davranış DEĞİL.
	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		return DEBUG_RAMP_TEST_TARGET
	var cap: int = max(1, int(round(player_enemy_cap(_player_count()) * _tier_crowding_scale())))
	if _run_phase == RunPhase.ENDLESS:
		cap += EndlessMathScript.extra_enemy_cap(_endless_layer) ## sonsuzda kat başına +3 (madde 269)
	return cap


## Oyuncu sayısına göre NİHAİ (son kademe, bkz. crowding_scale_at) yaratık tavanı: 1->120, 2->165, 3->210, 4->255, 5->300 (2026-11-09; eski 105/135/165/195/225 2026-11-07; 2026-10-17'de 105 + 21/oyuncu, 2026-10-19'da +50/oyuncu, 2026-10-10'da 150 + 30/oyuncu, ondan önce 250 + 50/oyuncu, bkz.
## max_concurrent_enemies notu). Erken kademelerde bu tavan _tier_crowding_scale ile ayrıca kısılır (değişmedi).
## Yaratık canı/kalkanı oyuncu sayısından BAĞIMSIZ olarak ayrı ölçeklenir - burası sadece sayı.
func player_enemy_cap(players: int) -> int:
	return maxi(1, max_concurrent_enemies + (maxi(1, players) - 1) * ENEMY_CAP_PER_EXTRA_PLAYER)


func _current_interval() -> float:
	## bkz. DEBUG_RAMP_TEST_ENABLED üstündeki GEÇİCİ TEST notu.
	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		return DEBUG_RAMP_TEST_SECONDS / float(DEBUG_RAMP_TEST_TARGET)
	var t: float = GameManager.game_time
	var solo_interval: float = max(min_interval, base_interval - t * difficulty_ramp)
	var player_multiplier: float = 1.0 + float(_player_count() - 1) * EXTRA_PLAYER_SPAWN_RATE
	return max(min_interval * 0.65, solo_interval / player_multiplier) / SPAWN_RATE_MULT


## DÜZELTME (KRİTİK - kullanıcı bildirimi #30: "bir süre sonra yaratıklar
## spawnlanmamaya başlıyor... fakat bir oyuncu çıkınca oyun devam etmeye
## başlıyor"): _spawn_wave_member()/_spawn_boss_group() eskiden SADECE
## get_first_node_in_group("player") (HOST'un KENDİ karakteri) sağ mı diye
## bakıyordu. Host öldüğünde ve revive hakkı kalmadığında o node birkaç
## saniye sonra queue_free() ile TAMAMEN kalkıyor (bkz. player.gd die()) -
## diğer TÜM oyuncular hâlâ hayattayken bile spawn SONSUZA KADAR duruyordu.
## "Bir oyuncu çıkınca düzeliyor" ipucu tam olarak host göçüyle açıklanıyor
## (bkz. network_manager.gd _on_peer_disconnected -> _refresh_host): yeni
## host'un KENDİ karakteri hayattaysa spawn o anda "tesadüfen" yeniden
## başlıyordu. Artık host'un kendi karakteri ölüyse hayattaki herhangi bir
## UZAK oyuncunun konumu kullanılıyor - TÜM oyuncular ölmeden (o durumda
## zaten is_game_over/_process en başta devreye girip return eder) spawn
## asla durmuyor.
## Kullanıcı isteği: "içerideyken yaratıklar içeri saldıramamalı" - ev
## içindeki (bkz. player.gd is_indoors/house_interior.gd) bir oyuncu bu
## kontrol için "dışarıda" sayılmaz, spawn onun için tetiklenmemeli. Çok
## oyunculuda başka bir oyuncu hâlâ dışarıdaysa spawn onun için normal
## devam etsin diye TÜM canlı oyuncular (yerel + uzak) taranıyor.
## DÜZELTME: seyyar satıcının güvenli bölgesindeki (bkz. GameManager.
## merchant_zone_active, player.gd is_in_merchant_zone) bir oyuncu da is_
## indoors ile AYNI şekilde "dışarıda" sayılmaz - kullanıcı isteği: "yeni
## yaratıklar spawn olmaz" (oyuncular bölgedeyken).
func _any_living_player_outdoors() -> bool:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		var local_indoors: bool = local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
		var local_in_merchant_zone: bool = local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
		if not local_indoors and not local_in_merchant_zone and not _underground(local_p):
			return true
	if NetworkManager.is_multiplayer_active:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			## Yerde yatan uzak oyuncu (kuklada is_dead=false gelir, bkz. main.gd state_snapshot) yerel oyuncuyla AYNI
			## kuralla sayılmaz - host kendi yerdeki oyuncusunu is_dead ile zaten dışlıyordu (çok oyunculu senkron
			## denetimi 2026-09-25; Suriyeli Hadime'nin gezen hayaleti de böylece spawn çapası olmaz).
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_in_merchant_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_in_merchant_zone and not _underground(rp):
				return true
	return false


## BUG DÜZELTMESİ (kullanıcı bildirimi: "evin içine girince yaratıklar
## görünmeye devam ediyor ve diğer oyunculada yaratıklar spawnlanmamaya
## başlıyor") - kök neden: bu fonksiyon _any_living_player_outdoors() ile
## AYNI "içerideki oyuncu dışarıda sayılmaz" kuralını uygulamıyordu; host
## eve girince (bkz. house_interior.gd - haritanın çok uzağına, ~(20000,0)
## ofsetine ışınlanıyor) spawn konumu olarak HÂLÂ host'un (artık ev içi)
## konumu dönüyordu, bu yüzden yeni yaratıklar hâlâ dışarıda olan diğer
## oyunculardan mil ötede doğuyordu - onlara göre "spawn durdu" gibi
## görünüyordu. Artık ÖNCELİK dışarıdaki canlı bir oyuncuda (önce yerel,
## sonra uzak); kimse dışarıda değilse (normal şartlarda buraya hiç
## gelinmez, bkz. çağıran taraftaki _any_living_player_outdoors kontrolü)
## son çare olarak herhangi bir canlı oyuncu kullanılıyor.
## bkz. _any_living_player_outdoors üstündeki AYNI seyyar satıcı notu -
## bölgedeki bir oyuncunun konumu da "dışarıda" adayı olarak seçilmemeli.
## DÜZELTME (kod tekrarını önlemek için, bkz. CLAUDE.md "iki ayrı yer"
## uyarısı): eskiden _find_any_living_player_position SADECE konum
## döndürüyordu; yön-yanlı spawn (bkz. _anchor_movement_direction) için
## AYNI "hangi oyuncu/uzak oyuncu çapa olacak" öncelik sırasını İKİNCİ bir
## yerde tekrar yazmak yerine, bu öncelik mantığı TEK bir yerde (burada)
## yaşıyor ve NODE'UN KENDİSİNİ döndürüyor - konum de yön de aynı seçimden
## türüyor.
func _find_any_living_player_anchor() -> Node:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	var local_alive: bool = local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true
	var local_indoors: bool = local_alive and local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
	var local_in_merchant_zone: bool = local_alive and local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
	if local_alive and not local_indoors and not local_in_merchant_zone and not _underground(local_p):
		return local_p
	var fallback: Node = null
	if NetworkManager.is_multiplayer_active:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			## Yerde yatan uzak oyuncu (kuklada is_dead=false gelir, bkz. main.gd state_snapshot) yerel oyuncuyla AYNI
			## kuralla sayılmaz - host kendi yerdeki oyuncusunu is_dead ile zaten dışlıyordu (çok oyunculu senkron
			## denetimi 2026-09-25; Suriyeli Hadime'nin gezen hayaleti de böylece spawn çapası olmaz).
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_in_merchant_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_in_merchant_zone and not _underground(rp):
				return rp
			if fallback == null:
				fallback = rp
	if local_alive:
		return local_p
	return fallback


func _find_any_living_player_position():
	var anchor: Node = _find_any_living_player_anchor()
	return anchor.global_position if anchor and is_instance_valid(anchor) else null


## Seçilen çapa oyuncunun/uzak oyuncunun O ANKİ hareket yönü - bkz.
## _spawn_wave_member'deki yön-yanlı spawn (kullanıcı isteği: "özellikle
## karakterlerin gittiği yönlerde karakterin yolunu kesecek şekilde
## spawnlanmalar olmalı"). Yerel oyuncu için gerçek CharacterBody2D.velocity;
## uzak oyuncu için _network_velocity (bkz. remote_player.gd - onun konumu
## move_and_slide DEĞİL dead-reckoning ile sürüklendiği için kendi built-in
## velocity'si hep sıfır kalır, _network_velocity gerçek hareketi yansıtan
## tek alan). Oyuncu duruyorsa Vector2.ZERO döner - çağıran taraf bunu "yön
## yanlılığı YOK, tam rastgele" olarak yorumlar.
func _anchor_movement_direction(anchor: Node) -> Vector2:
	if not anchor or not is_instance_valid(anchor):
		return Vector2.ZERO
	var v: Vector2 = Vector2.ZERO
	if "_network_velocity" in anchor:
		v = anchor._network_velocity
	elif "velocity" in anchor:
		v = anchor.velocity
	if v.length() > 5.0:
		return v.normalized()
	return Vector2.ZERO


## bkz. POWER_LEVEL_PER_TIER üstündeki not - takım o anki Kademe için
## "beklenenden" ne kadar yüksek seviyedeyse o kadar ekstra yaratık.
func _power_extra_spawn_count() -> int:
	var expected_level: float = float(_current_tier()) * POWER_LEVEL_PER_TIER
	var team_lvl: int = GameManager.team_level
	if GameModeScript.is_pvp():
		team_lvl = maxi(team_lvl, PvpNetScript.top_team_level()) ## iki takımın ayrı seviyesi var: zorluk yükseğine göre
	var levels_over: float = float(team_lvl) - expected_level
	if levels_over <= 0.0:
		return 0
	return clampi(int(levels_over / POWER_EXTRA_SPAWN_PER_LEVELS_OVER), 0, POWER_MAX_EXTRA_SPAWNS)


## ==============================================================================
## KADEME KAPISI (kullanıcı isteği: "Kademe ilerlemelerinde öldüremediğim yaratıkların yerini yeni kademe
## yaratıklar alıyor, eskilerini öldürmeden yeni kademedekilerin gelememesi lazım")
## Kademe zamana göre ilerler (_current_tier) ama SPAWN kademesi (_spawn_tier) ona ancak önceki kademelerin
## SAĞ KALAN normal yaratıkları öldürülünce yetişir. Kapı kapalıyken yeni yaratık HİÇ doğmaz (eski kademeyi
## sonsuz doğurmak temizlemeyi imkânsız kılardı); son yaratık ölünce yeni kademenin listesiyle spawn başlar.
## Bosslar bu kapıya tabi DEĞİL: kendi zaman tetikleyicileriyle (NEW_BOSS_TIERS) gelmeye devam eder ve
## sağ kalan bir boss kapıyı tutmaz. Oyun süresi/boss zamanlaması hiçbir zaman durmaz - en kötü ihtimalle
## (ör. ulaşılamayan tek bir eski yaratık) yeni yaratık gelmez, oyun kilitlenmez.
## Sağ kalan yaratık "spawn_tier" meta'sıyla (bkz. _spawn_regular_at) işaretlenir; meta'sı olmayanlar
## (bosslar, sonradan çağrılanlar, test yaratıkları) saymaz.
## ==============================================================================
var _spawn_tier: int = 1

## KULLANICI BİLDİRİMİ: "bazen seyyar satıcı spawnlandığında veya kademe atlandığında yaratıklar spawnlanmamaya başlıyor".
## KÖK NEDEN (Kademe kapısı, yukarıdaki not): kapı, eski kademeden sağ kalan HER yaratık ölene kadar kapalı kalıyordu.
## Kademe geçişinde ekranda hep onlarca eski yaratık vardır; biri bile ulaşılamaz/uzakta takılı kalırsa (satıcı bariyerinin
## kenarında, oyuncular bölgeye girip onu hedef dışı bırakınca terk edilmiş, duvar dibinde sıkışmış, çok uzağa savrulmuş...)
## kapı SÜRESİZ kapalı kalıp hiçbir yeni yaratık doğmuyordu - üstelik tek kalan yaratığın nerede olduğunu oyuncu göremiyor.
## İki güvenlik eklendi (kapının asıl amacı - "eskiler temizlenmeden yenileri gelmesin" - yakındaki yaratıklar için aynen duruyor):
##  1) SADECE herhangi bir canlı oyuncunun GATE_SURVIVOR_RADIUS'u içindeki eski yaratıklar kapıyı tutar; çok uzaktakiler sayılmaz.
##  2) Kapı en fazla GATE_MAX_WAIT_MSEC bekler; süre dolunca (kimse öldürmese bile) yeni kademe için açılır.
## 2026-10-05: kullanıcı "kademe, önceki kademenin yaratıkları TAMAMEN öldüğünde başlamalı" dedi; 30 sn'lik bekleme sınırı kalabalık
## bir kademeyi temizlemeye yetmiyordu (kademe yaratıklar sağken başlıyordu) -> 90 sn. Uzaktakiler/ulaşılamazlar için güvenlik hâlâ var.
const GATE_SURVIVOR_RADIUS := 1600.0
const GATE_MAX_WAIT_MSEC := 90000
var _gate_wait_started_msec: int = 0

## 2026-10-06 KULLANICI BİLDİRİMİ: "kademe aralarında yaratıklar bi anda gelmemeye başlıyor". Kök neden (ölçüldü, headless gerçek akış): kapı
## kapalıyken HİÇ yaratık doğmuyor ve kapıyı tutanlar hep oyuncunun GÖRÜŞ ALANI DIŞINDA (görüş ~250x350 px, doğuş halkası 480-840 px)
## yavaş (~40 px/sn) yürüyen eski kademe yaratıkları: oyuncu görmediği/vuramadığı yaratığı bekliyor, boş geçen süre onların yürüme süresi
## (kusursuz öldürücüyle bile ~8 sn, gerçek oyunda çok daha uzun). Düzeltme: kapı GATE_RUSH_DELAY_MSEC'ten uzun beklerse kapıyı tutan,
## HİÇBİR oyuncunun görüş elipsinde olmayan eski yaratıklar GATE_RUSH_SPEED_MULT kat hızlı yaklaşır; görüşe girince normal hıza döner
## (oyuncu hızlanmış yaratık görmez, sadece yürüme süresi kısalır). Kapı açılınca/zaman aşımında hepsi sıfırlanır. Kural (eskiler
## ölmeden yeni kademe başlamaz) aynı; sadece boş süre kısalır. Hız, C++ "rage" çarpan kanalından gider (enemy.gd set_gate_rush).
const VisionFogScript := preload("res://scripts/vision_fog.gd")
const GATE_RUSH_DELAY_MSEC := 1000
const GATE_RUSH_SPEED_MULT := 3.0
const GATE_RUSH_VISION_MARGIN := 1.3 ## görüş elipsinin (normalleştirilmiş 1.0) bu kadar katından uzaktakiler hızlanır
var _gate_rush_active: bool = false

## 2026-10-14 KULLANICI BİLDİRİMİ: "kademe atlamalarında bazen bazı yaratıklar bir yere takılınca oyun sonraki kademeye geçmiyor". Kapıyı
## tutan yaratık hızlansa bile duvar/su köşesinde sıkışıp hiç ilerlemiyorsa (ya da kademe bossu görüş dışında takılıysa: boss tutuşunun
## zaman aşımı YOK) kapı 90 sn dolana kadar (boss için hiç) açılmıyordu. Kural (eskiler ölmeden yeni kademe yok) aynı; takılanı oyuncunun
## görüşü DIŞINDA, ona en yakın doğuş halkasına ışınlarız (enemy.gd teleport_to), oradan yürüyüp öldürülür.
const GATE_RESCUE_DELAY_MSEC := 12000 ## kapı/boss tutuşu bu kadar sürüp yaratık hâlâ görüş dışındaysa ışınla (sonra aynı aralıkla tekrar)
const BOSS_HOLD_RESCUE_MSEC := 30000
var _boss_hold_started_msec: int = 0


## Yaratığı en yakın canlı oyuncunun doğuş halkasına (görüş elipsinin dışı, su/ev değil) taşır.
func _rescue_stuck_enemy(e: Node, anchors: Array[Vector2]) -> void:
	if anchors.is_empty() or not e.has_method("teleport_to"):
		return
	var from: Vector2 = (e as Node2D).global_position
	var nearest: Vector2 = anchors[0]
	for ap: Vector2 in anchors:
		if ap.distance_squared_to(from) < nearest.distance_squared_to(from):
			nearest = ap
	e.teleport_to(_random_spawn_position(nearest, e.is_in_group("boss")))


## Kademe saati bir bossun yüzünden duruyorsa ve o boss HİÇBİR oyuncunun görüşünde değilse (takılı) BOSS_HOLD_RESCUE_MSEC'te bir ışınla.
func _boss_hold_rescue_tick() -> void:
	if _tier_bosses.is_empty() or not is_tier_held_by_boss():
		_boss_hold_started_msec = 0
		return
	var now_msec: int = Time.get_ticks_msec()
	if _boss_hold_started_msec == 0:
		_boss_hold_started_msec = now_msec
		return
	if now_msec - _boss_hold_started_msec < BOSS_HOLD_RESCUE_MSEC:
		return
	var anchors: Array[Vector2] = _living_player_positions()
	if anchors.is_empty():
		return
	var vision_r: float = VisionFogScript.current_radius(get_tree())
	for tier in _tier_bosses.keys():
		for b in _tier_bosses[tier]:
			if not is_instance_valid(b) or b.get("is_dead") == true or not (b is Node2D):
				continue
			var seen: bool = false
			for ap: Vector2 in anchors:
				if VisionFogScript.normalized_distance((b as Node2D).global_position - ap, vision_r, VisionFogScript.VISION_WIDTH_SCALE) <= GATE_RUSH_VISION_MARGIN:
					seen = true
					break
			if not seen:
				_rescue_stuck_enemy(b, anchors)
	_boss_hold_started_msec = now_msec ## bir sonraki ışınlama bir aralık sonra (boss yaklaşıp oyuncuyla karşılaşsın)


## Kapı beklerken kapıyı tutan, görüş dışındaki eski yaratıkları hızlandırır; bekleme bitince (ya da hiç yokken) hızları sıfırlar.
## _check_tier_announcement'tan çağrılır (kapı beklerken 250 ms'de bir, bekleme yokken her kare ama hemen çıkar).
func _gate_rush_tick() -> void:
	var now_msec: int = Time.get_ticks_msec()
	var wait_started: int = _gate_wait_started_msec
	var waiting: bool = wait_started != 0 and now_msec - wait_started >= GATE_RUSH_DELAY_MSEC
	if not waiting and not _gate_rush_active:
		return
	var gate_tier: int = _current_tier()
	var anchors: Array[Vector2] = _living_player_positions()
	var vision_r: float = VisionFogScript.current_radius(get_tree())
	var any_rushed: bool = false
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.has_method("set_gate_rush"):
			continue
		if e.is_in_group("boss"):
			continue ## bossun kendi hız çarpanı (Balkabağı atılışı) bu döngüce sıfırlanmasın
		var want: float = 1.0
		if waiting and e.get("is_dead") != true and not e.is_in_group("boss"):
			var t: int = int(e.get_meta("spawn_tier", 0))
			if t > 0 and t < gate_tier and not anchors.is_empty():
				var holds_gate: bool = false ## _older_tier_survivor_count ile aynı: bir oyuncunun GATE_SURVIVOR_RADIUS'u içinde
				var in_sight: bool = false
				for ap: Vector2 in anchors:
					var off: Vector2 = (e as Node2D).global_position - ap
					if off.length_squared() <= GATE_SURVIVOR_RADIUS * GATE_SURVIVOR_RADIUS:
						holds_gate = true
					if VisionFogScript.normalized_distance(off, vision_r, VisionFogScript.VISION_WIDTH_SCALE) <= GATE_RUSH_VISION_MARGIN:
						in_sight = true
				if holds_gate and not in_sight:
					want = GATE_RUSH_SPEED_MULT
					any_rushed = true
					## Hızlanmaya rağmen GATE_RESCUE_DELAY_MSEC'tir kapıyı tutuyorsa duvar/su kenarında TAKILMIŞTIR: görüş dışında
					## doğuş halkasına ışınla (görünür ışınlanma yok), oradan hızlı yaklaşıp ölsün.
					if now_msec - wait_started >= GATE_RESCUE_DELAY_MSEC and now_msec - int(e.get_meta("gate_rescue_msec", -GATE_RESCUE_DELAY_MSEC)) >= GATE_RESCUE_DELAY_MSEC: ## varsayılan "hiç ışınlanmadı" = uzun önce (0 olsa oyun açılışından <12 sn sonra ışınlama engellenirdi)
						e.set_meta("gate_rescue_msec", now_msec)
						_rescue_stuck_enemy(e, anchors)
		e.set_gate_rush(want)
	_gate_rush_active = any_rushed


## Canlı TÜM oyuncuların (yerel + uzak; ev içi/satıcı bölgesi dahil) dünya konumları - kapının "yakınlık" ölçütü için.
func _living_player_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		out.append((local_p as Node2D).global_position)
	if NetworkManager.is_multiplayer_active:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and rp.get("is_dead") != true:
				out.append((rp as Node2D).global_position)
	return out


func _older_tier_survivor_count(time_tier: int) -> int:
	var n: int = 0
	var anchors: Array[Vector2] = _living_player_positions()
	var radius_sq: float = GATE_SURVIVOR_RADIUS * GATE_SURVIVOR_RADIUS
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.is_in_group("boss"):
			continue
		var t: int = int(e.get_meta("spawn_tier", 0))
		if t > 0 and t < time_tier:
			## Hiçbir oyuncunun yakınında olmayan yaratık kapıyı tutmaz (oyuncu listesi boşsa - ör. testler - hepsi sayılır).
			if not anchors.is_empty():
				var near: bool = false
				for ap in anchors:
					if ap.distance_squared_to((e as Node2D).global_position) <= radius_sq:
						near = true
						break
				if not near:
					continue
			n += 1
	return n


## Şu an spawn'da kullanılacak kademe; kapı kapalıysa (eski kademeden yakında sağ kalan var) 0.
func _resolve_spawn_tier() -> int:
	var time_tier: int = _current_tier()
	if _spawn_tier < time_tier:
		if _older_tier_survivor_count(time_tier) == 0:
			_open_gate(time_tier)
		else:
			var now_msec: int = Time.get_ticks_msec()
			if _gate_wait_started_msec == 0:
				_gate_wait_started_msec = now_msec
			elif now_msec - _gate_wait_started_msec >= GATE_MAX_WAIT_MSEC:
				_open_gate(time_tier) ## zaman aşımı: eski yaratıklar yüzünden spawn asla durmasın
	else:
		_gate_wait_started_msec = 0
	return _spawn_tier if _spawn_tier >= time_tier else 0


## Kapı açıldı: yeni kademenin dalgası beklemeden gelsin. Doğuş susturulmuşsa (sayaç bir dalga aralığından büyük) dokunulmaz.
func _open_gate(time_tier: int) -> void:
	_spawn_tier = time_tier
	_gate_wait_started_msec = 0
	if _spawn_timer <= WAVE_INTERVAL:
		_spawn_timer = 0.0


## Yeni kademe şu an eski kademenin sağ kalanlarını mı bekliyor (HUD/test için).
func is_tier_gate_waiting() -> bool:
	var time_tier: int = _current_tier()
	return _spawn_tier < time_tier and _older_tier_survivor_count(time_tier) > 0


## Spawn çapası olabilecek TÜM canlı, dışarıdaki oyuncular (yerel + uzak) - bkz. _find_any_living_player_anchor
## (aynı "içerideki/satıcı bölgesindeki oyuncu dışarıda sayılmaz" kuralı).
func _outdoor_living_players() -> Array[Node]:
	var out: Array[Node] = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		var indoors: bool = local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
		var in_zone: bool = local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
		if not indoors and not in_zone and not _underground(local_p):
			out.append(local_p)
	if NetworkManager.is_multiplayer_active:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			## Yerde yatan uzak oyuncu (kuklada is_dead=false gelir, bkz. main.gd state_snapshot) yerel oyuncuyla AYNI
			## kuralla sayılmaz - host kendi yerdeki oyuncusunu is_dead ile zaten dışlıyordu (çok oyunculu senkron
			## denetimi 2026-09-25; Suriyeli Hadime'nin gezen hayaleti de böylece spawn çapası olmaz).
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_zone and not _underground(rp):
				out.append(rp)
	return out


## ZİNDAN (madde 373): zindandaki oyuncu ana haritanın doğuş çapası olmaz (zindanın kendi sakinleri var, guard_camps.gd zindan kampları).
static func _underground(n: Node) -> bool:
	if n.get("in_limbo") == true: ## ruh hâlindeki oyuncu (madde 438) da doğuş çapası olmaz - dünyada değil
		return true
	## PvPvE takım üssündeki oyuncu (madde 607) satıcı bölgesindeki gibi doğuş çapası olmaz: kasılmak için üsten çıkmak gerekir.
	if n is Node2D and BaseZonesScript.shelters((n as Node2D).global_position):
		return true
	var v: Variant = n.get("in_dungeon")
	return v != null and str(v) != ""


## Kullanıcı isteği: "önünü kesmeye çalışsınlar oyuncuların" (çoğul) - dalga dışarıdaki TÜM oyunculara bölünür, böylece
## baskı sadece host'un karakterine değil herkese dağılır. Kimse dışarıda değilse _find_any_living_player_anchor.
func _wave_anchors() -> Array[Node]:
	var out: Array[Node] = _outdoor_living_players()
	if out.is_empty():
		var fallback: Node = _find_any_living_player_anchor()
		if fallback:
			out.append(fallback)
	return out


## Pusu noktası: center'dan bias_dir yönünde, oyuncuyla arasında bir orman duvarı olan (düz çizgi duvara
## çarpan) serbest bir konum. Bulunamazsa null (çağıran normal spawn'a düşer).
func _ambush_spawn_position(center: Vector2, bias_dir: Vector2) -> Variant:
	var half_arc: float = deg_to_rad(AMBUSH_ARC_DEG) * 0.5
	for _attempt in range(AMBUSH_ATTEMPTS):
		var angle: float = bias_dir.angle() + randf_range(-half_arc, half_arc)
		var dist: float = randf_range(min_spawn_distance, max_spawn_distance + AMBUSH_EXTRA_DISTANCE)
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * dist
		if _spawn_point_invalid(pos):
			continue
		if EnemyPathingScript.line_blocked(center, pos):
			return pos
	return null


## ---------- DALGA DOĞUŞU (bkz. sınıf başındaki "DALGA DOĞUŞU" bloğu) ----------
func _process_waves(delta: float) -> void:
	var before: float = _spawn_timer
	_spawn_timer -= delta
	_wave_check_accum += delta
	if _wave_check_accum >= WAVE_CHECK_SECONDS or (before > 0.0 and _spawn_timer <= 0.0):
		_wave_check_accum = 0.0
		_wave_tick()
	_drain_wave_queue(delta)


## Vakti geldiyse yeni dalga, gelmediyse (yer açıldıysa) bekleyen kısımdan bir küme.
func _wave_tick() -> void:
	## Kademe kapısı (bkz. yukarıdaki not): eski kademeden sağ kalan varken yeni yaratık doğmaz; eski kademenin bekleyenleri düşer.
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		_clear_wave()
		return
	if _spawn_timer <= 0.0 and _start_wave(tier):
		return
	_release_wave_group(tier, false)


## Şimdi başlayan dalganın kaç saniyelik doğuşu taşıdığı. 0 = bu kademenin kalan süresi önceki dalgaya katıldı.
## held = kademe saati bir boss yüzünden duruyor (dalgalar tam boy sürer); son kademede sınır yok.
static func wave_window(tier_time: float, tier: int, tier_dur: float, held: bool) -> float:
	if held or tier >= LAST_TIER:
		return WAVE_INTERVAL
	var left: float = float(tier) * tier_dur - tier_time
	if left < WAVE_MIN_TAIL:
		return 0.0
	return left if left < WAVE_INTERVAL + WAVE_MIN_TAIL else WAVE_INTERVAL


func _start_wave(tier: int) -> bool:
	var held: bool = is_tier_held_by_boss()
	var now: float = _tier_time()
	var window: float = wave_window(now, tier, tier_duration, held)
	if window <= 0.0 or _spawnable_roster(tier).is_empty():
		return false
	var anchors: Array[Node] = _wave_anchors()
	if anchors.is_empty():
		return false
	_clear_wave()
	_spawn_timer = WAVE_INTERVAL / _tier_clock_rate() ## madde 868: hızlı ilk kademelerde dalgalar da sıklaşır (kademe başına dalga sayısı aynı)
	var last_of_tier: bool = not held and tier < LAST_TIER and now + window >= float(tier) * tier_duration - 0.01
	_elite_lookahead = window if last_of_tier else 0.0
	_wave_pending = _wave_size(window, anchors)
	_release_wave_group(tier, true)
	return true


## Dalgadaki yaratık sayısı = eski sürekli akışın `window` sn'de doğuracağı sayı: tetiklenme sayısı x (1 + güç ekstrası, bkz.
## _power_extra_spawn_count) + hareket edip önünde duvar olan oyuncuların payı için pusu fazlası.
func _wave_size(window: float, anchors: Array[Node]) -> int:
	var ticks: float = window / _current_interval()
	var total: float = ticks * float(1 + _power_extra_spawn_count())
	var pack_extra: float = float(AMBUSH_PACK_MIN + AMBUSH_PACK_MAX) * 0.5 - 1.0
	for anchor: Node in anchors:
		var dir: Vector2 = _anchor_movement_direction(anchor)
		if dir != Vector2.ZERO and _ambush_spawn_position((anchor as Node2D).global_position, dir) != null:
			total += ticks / float(anchors.size()) * AMBUSH_PACK_CHANCE * pack_extra
	if _run_phase != RunPhase.ENDLESS and _tier_boss_alive(LAST_TIER):
		total *= FINAL_BOSS_WAVE_MULT
	return maxi(1, roundi(total))


## madde 868 (ada denge planı): SON boss yaşarken sıradan dalgalar yarı boy - dövüş bossa odaklansın (kayıt: K10'da en çok hasar golem/ağaçtan).
const FINAL_BOSS_WAVE_MULT := 0.5


## Bekleyenlerden tavana sığan kadarını kümeler halinde kuyruğa koyar. Dalganın başı dışında (first = false) yalnız yeterince yer
## açılınca (tavanın WAVE_REFILL_FRACTION'ı ya da bekleyenin tamamı) - tek tek damlama olmasın.
func _release_wave_group(tier: int, first: bool) -> void:
	if _wave_pending <= 0 or not _wave_queue.is_empty():
		return
	var cap: int = _scaled_enemy_cap()
	var room: int = cap - _regular_enemy_count()
	if room <= 0 or (not first and room < mini(_wave_pending, ceili(float(cap) * WAVE_REFILL_FRACTION))):
		return
	var anchors: Array[Node] = _wave_anchors()
	if anchors.is_empty():
		return
	var count: int = mini(_wave_pending, room)
	_wave_pending -= count
	_queue_clumps(count, tier, anchors)


func _queue_clumps(count: int, tier: int, anchors: Array[Node]) -> void:
	anchors.shuffle() ## bölünmeyen artık hep aynı oyuncuya gitmesin
	for a in range(anchors.size()):
		var share: int = count / anchors.size() + (1 if a < count % anchors.size() else 0)
		if share <= 0:
			continue
		var anchor_pos: Vector2 = (anchors[a] as Node2D).global_position
		var bias_dir: Vector2 = _anchor_movement_direction(anchors[a])
		var clumps: int = clampi(ceili(float(share) / float(WAVE_CLUMP_SIZE)), 1, WAVE_MAX_CLUMPS)
		for c in range(clumps):
			var size: int = share / clumps + (1 if c < share % clumps else 0)
			var center: Variant = null
			if bias_dir != Vector2.ZERO and randf() < AMBUSH_PACK_CHANCE:
				center = _ambush_spawn_position(anchor_pos, bias_dir)
			if center == null:
				center = _random_spawn_position(anchor_pos, false, bias_dir)
			for i in range(size):
				_wave_queue.append({"center": center, "anchor": anchor_pos, "index": i, "size": size, "tier": tier})


## Kümenin i. üyesinin konumu: 0. üye küme merkezi, diğerleri çevresinde; oyuncuya merkezden (en az doğuş uzaklığından) yakın düşmez.
func _wave_member_position(center: Vector2, anchor_pos: Vector2, index: int, size: int) -> Vector2:
	if index == 0:
		return center
	var radius: float = WAVE_CLUMP_SPACING * sqrt(float(size))
	var keep: float = minf(center.distance_to(anchor_pos), min_spawn_distance)
	for _attempt in range(8):
		var candidate: Vector2 = center + Vector2.from_angle(randf() * TAU) * radius * sqrt(randf())
		if candidate.distance_to(anchor_pos) >= keep and not _spawn_point_invalid(candidate) \
				and not BaseZonesScript.near_any(candidate, BASE_SPAWN_MARGIN):
			return candidate
	return center


func _drain_wave_queue(delta: float) -> void:
	if _wave_queue.is_empty():
		_wave_spawn_accum = 0.0
		return
	_wave_spawn_accum = minf(_wave_spawn_accum + delta * WAVE_SPAWN_PER_SECOND, float(WAVE_MAX_SPAWNS_PER_FRAME))
	if _wave_spawn_accum < 1.0:
		return
	var room: int = _scaled_enemy_cap() - _regular_enemy_count()
	while _wave_spawn_accum >= 1.0 and not _wave_queue.is_empty():
		if room <= 0: ## tavan bu arada başka yoldan doldu (sudan pusu vb.): kalanlar yine beklesin
			_wave_pending += _wave_queue.size()
			_wave_queue.clear()
			return
		_spawn_wave_member(_wave_queue.pop_front())
		_wave_spawn_accum -= 1.0
		room -= 1


## Madde 463 (2026-11-08): derin orman biyomu ana haritadan kalktı -> ek derin orman hattı ve "1-2 kademe ileriden" kuralı (madde 395) silindi.
func _spawn_wave_member(entry: Dictionary) -> void:
	var tier: int = int(entry["tier"])
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return
	## ELİT önce atılır: elitse yaratık kimliği ELİT TABLOSUNDAN (ELITE_BY_TIER; sonsuzda 5 elitten biri) seçilir, değilse roster'dan.
	var elite: bool = _roll_elite_for(tier)
	var id: String = (_pick_elite_id(tier) if elite else roster[randi() % roster.size()])
	var spawn_pos: Vector2 = _wave_member_position(entry["center"], entry["anchor"], int(entry["index"]), int(entry["size"]))
	## Sonsuz modda roster 15'te kalır ama istatistik kademesi katla büyür (bkz. ZAFER + SONSUZ MOD bloğu); normalde scale_tier == tier.
	if _spawn_regular_at(id, spawn_pos, tier, _scale_tier_for(tier), elite) == null and elite:
		_unroll_elite(tier)


func _clear_wave() -> void:
	_wave_pending = 0
	_wave_queue.clear()


## Sıradan (boss olmayan) yaratığı verilen noktada doğurur + istatistik + yayın. _spawn_wave_member ve Kara Bataklık sudan pusu ortak yolu.
func _spawn_regular_at(id: String, spawn_pos: Vector2, tier: int, scale_tier: int, elite: bool) -> Node:
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, spawn_pos, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier) ## bkz. Kademe kapısı notu (_older_tier_survivor_count) - ROSTER kademesi, ölçek değil
	_apply_base_stats(enemy, pool_stats(id, scale_tier, elite)) ## hesaplanan taban (elit: P = kademe + 2), kademe ölçeğinden ÖNCE
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	# Global güçlendirme - tier scaling SONRASI uygulanır (zaten ölçeklenmiş
	# değerlerin üstüne eklenir, katlanarak büyümez)
	_apply_global_buff(enemy)
	if elite:
		_apply_elite(enemy)

	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		## İstemci istatistiği bu sayıdan hesaplıyor (apply_tier_scaling) - sonsuzda host'la AYNI ölçek kademesi gitmeli.
		_announce_spawn(enemy, id, spawn_pos, scale_tier, false, network_id, false, elite)
	return enemy


## ---------- KARA BATAKLIK SUDAN PUSU (bataklik_tehlike.gd; yalnız host) ----------
## PUSU_WADE_MIN sn kesintisiz suda kalan dışarıdaki (yerel / uzak) oyuncunun yakınındaki suda, yoklama başına PUSU_CHANCE ile: önce PUSU_WARN sn
## kabarcık uyarısı (fx_su_pusu.gd, herkese `_rpc_water_ambush_fx`), sonra 2-3 sıradan yaratık (uçanlar hariç, elit yok) normal doğuş yayınıyla.
## Kademe kapısı + yaratık tavanı geçerli; oyuncu başına PUSU_COOLDOWN. Suda mı: WadeFx.is_wading (host'ta kuklalar için de çalışır).
const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
const FxSuPusuScript := preload("res://scripts/fx_su_pusu.gd")
var _water_ambush_on: int = -1 ## -1 = henüz bakılmadı (harita koşu boyunca değişmez)
var _water_ambush_accum: float = 0.0
var _water_wade_time: Dictionary = {} ## oyuncu örnek kimliği -> kesintisiz suda geçen sn
var _water_ambush_cd: Dictionary = {} ## oyuncu örnek kimliği -> kalan bekleme sn


func _process_water_ambush(delta: float) -> void:
	if _water_ambush_on < 0:
		_water_ambush_on = 1 if BataklikTehlike.enabled() else 0
	if _water_ambush_on == 0:
		return
	_water_ambush_accum += delta
	if _water_ambush_accum < BataklikTehlike.PUSU_CHECK:
		return
	var step: float = _water_ambush_accum
	_water_ambush_accum = 0.0
	var main_node: Node = get_tree().current_scene
	var wade: Node = main_node.get_node_or_null("WadeFx") if main_node else null
	if wade == null or not wade.has_method("is_wading"):
		return
	var seen := {}
	for p: Node in _outdoor_living_players():
		if not (p is Node2D):
			continue
		var key: int = p.get_instance_id()
		seen[key] = true
		var cd: float = maxf(float(_water_ambush_cd.get(key, 0.0)) - step, 0.0)
		_water_ambush_cd[key] = cd
		if not bool(wade.call("is_wading", p)):
			_water_wade_time[key] = 0.0
			continue
		var wt: float = float(_water_wade_time.get(key, 0.0)) + step
		_water_wade_time[key] = wt
		if BataklikTehlike.pusu_ready(wt, cd) and randf() < BataklikTehlike.PUSU_CHANCE:
			if _start_water_ambush((p as Node2D).global_position, wade):
				_water_ambush_cd[key] = BataklikTehlike.PUSU_COOLDOWN
				_water_wade_time[key] = 0.0
	for key in _water_wade_time.keys():
		if not seen.has(key):
			_water_wade_time.erase(key)
			_water_ambush_cd.erase(key)


## Pusuyu kurar (uyarı görseli + gecikmeli doğuş). Kurulamadıysa (kapı / tavan / suda yer yok) false - bekleme başlamaz.
func _start_water_ambush(center: Vector2, wade: Node) -> bool:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		return false
	var roster: Array = _spawnable_roster(tier).filter(func(i: String) -> bool: return BataklikTehlike.pusu_id_ok(i))
	if roster.is_empty():
		return false
	var n: int = mini(randi_range(BataklikTehlike.PUSU_PACK_MIN, BataklikTehlike.PUSU_PACK_MAX), _scaled_enemy_cap() - _regular_enemy_count())
	if n <= 0:
		return false
	var spots: PackedVector2Array = _water_ambush_spots(center, n, wade)
	if spots.is_empty():
		return false
	var ids: Array = []
	for i in range(spots.size()):
		ids.append(roster[randi() % roster.size()])
	_spawn_water_ambush_fx(spots)
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		for pid in NetworkManager.game_ready_peers():
			_rpc_water_ambush_fx.rpc_id(int(pid), spots)
	get_tree().create_timer(BataklikTehlike.PUSU_WARN, false).timeout.connect(_finish_water_ambush.bind(spots, ids, tier))
	return true


## Oyuncunun çevresinde (PUSU_DIST_MIN..MAX) suyun içinde, doğuşa uygun, birbirinden ayrık en çok n nokta.
func _water_ambush_spots(center: Vector2, n: int, wade: Node) -> PackedVector2Array:
	var out := PackedVector2Array()
	for _i in range(n):
		for _attempt in range(BataklikTehlike.PUSU_ATTEMPTS):
			var pos: Vector2 = (center + Vector2.from_angle(randf() * TAU) * randf_range(BataklikTehlike.PUSU_DIST_MIN, BataklikTehlike.PUSU_DIST_MAX)).floor()
			if float(wade.call("water_at", pos)) <= 0.0 or _spawn_point_invalid(pos):
				continue
			var crowded: bool = false
			for q in out:
				if q.distance_to(pos) < 16.0:
					crowded = true
					break
			if not crowded:
				out.append(pos)
				break
	return out


func _finish_water_ambush(spots: PackedVector2Array, ids: Array, tier: int) -> void:
	if GameManager.is_game_over or (NetworkManager.is_multiplayer_active and not NetworkManager.is_host):
		return
	var scale_tier: int = _scale_tier_for(tier)
	for i in range(mini(spots.size(), ids.size())):
		if _regular_enemy_count() >= _scaled_enemy_cap():
			return
		var enemy: Node = _spawn_regular_at(str(ids[i]), spots[i], tier, scale_tier, false)
		if enemy:
			enemy.set_meta("water_ambush", true)


func _spawn_water_ambush_fx(spots: PackedVector2Array) -> void:
	var main_node: Node = get_tree().current_scene
	if main_node == null:
		return
	for p in spots:
		var fx: Node2D = FxSuPusuScript.new()
		fx.position = p.floor()
		main_node.add_child(fx)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_water_ambush_fx(spots: PackedVector2Array) -> void:
	if not NetworkManager._from_host():
		return
	_spawn_water_ambush_fx(spots)



## Şu an doğabilecek kademe bossları (kademe -> kimlikler): seçili haritanın profilindeki "bosslar" tablosu (madde 682; Aşama 3'ün boss
## dağıtımı), tablosu olmayan harita (ana, Ayaz Dağı) ANA HARİTANIN tablosunu (NEW_BOSS_TIERS) kullanır.
func _active_boss_tiers() -> Dictionary:
	return boss_tiers_for_map(MapProfilesScript.current_id())


static func boss_tiers_for_map(map_id: String) -> Dictionary:
	if MapProfilesScript.is_test_map_id(map_id):
		return {} ## TEST HARİTASI (madde 731): kademe bossu yok, bosslar debug menüsünden
	var t: Variant = MapProfilesScript.get_profile(map_id).get("bosslar", null)
	return t if t is Dictionary and not (t as Dictionary).is_empty() else NEW_BOSS_TIERS


## Bu kimlik listesinde gece bossu var mı (bkz. NIGHT_BOSS_IDS).
static func needs_night(ids: Array) -> bool:
	for id in ids:
		if NIGHT_BOSS_IDS.has(str(id)):
			return true
	return false


## Verilen kimliklerden sağ olan boss düğümleri ("boss" grubu).
func _living_bosses_of(ids: Array) -> Array:
	var out: Array = []
	for b: Node in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and b.get("is_dead") != true and ids.has(str(b.get_meta("creature_id", ""))):
			out.append(b)
	return out


func _check_boss_tiers() -> void:
	var boss_tiers: Dictionary = _active_boss_tiers()
	if boss_tiers.is_empty():
		return
	var t: float = _tier_time() ## Kademe saati (boss kapısı - bkz. _tier_time)
	_resolve_spawn_tier() ## Kademe kapısı: boss, kademesi BAŞLAMADAN (önceki kademenin yaratıkları ölmeden) doğmaz
	for tier in boss_tiers.keys():
		if _boss_tiers_spawned.has(tier) or _spawn_tier < int(tier):
			continue
		var trigger_time: float = (tier - 1) * tier_duration + tier_duration * boss_trigger_fraction
		if t >= trigger_time:
			if needs_night(boss_tiers[tier]) and not _night_ready_for_boss():
				continue ## gece kilidi istendi, derin geceyi bekliyor (bir sonraki bakışta tekrar)
			_boss_tiers_spawned[tier] = true
			var spawned: Array = _spawn_boss_group(boss_tiers[tier], tier)
			if spawned.is_empty():
				_boss_tiers_spawned.erase(tier) ## hiç doğmadı (ör. o an canlı oyuncu çapası yoktu): sonraki bakışta yeniden dene
			elif int(tier) == LAST_TIER:
				_final_spawned = true ## SON boss: hepsi ölünce zafer (bkz. _check_victory)
				_final_bosses = spawned


## Gece bossu için gece hazır mı: atmosfer varsa gece kilidini ister ve derin gece olunca true döner; atmosfer yoksa (test/ana menü) hemen true.
func _night_ready_for_boss() -> bool:
	var atmo: Node = get_tree().get_first_node_in_group("atmosphere")
	if atmo == null or not atmo.has_method("set_night_lock"):
		return true
	atmo.call("set_night_lock", true)
	return bool(atmo.call("is_deep_night"))


## Doğan boss düğümlerini döner (boş = hiçbiri doğmadı).
func _spawn_boss_group(ids: Array, tier: int) -> Array:
	var anchor_pos = _find_any_living_player_position()
	if anchor_pos == null:
		return []
	var spawned_bosses: Array = []
	for id in ids:
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, _random_spawn_position(anchor_pos, true), network_id)
		if not enemy:
			continue
		spawned_bosses.append(enemy)
		enemy.add_to_group("boss")
		_setup_boss_enemy(enemy, id, tier) ## host ve istemci AYNI kurulum (bkz. _rpc_client_spawn_creature)
		if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
			_announce_spawn(enemy, id, enemy.global_position, tier, true, network_id, true, false)
	## Kademe boss kapısı (bkz. _tier_time): bu kademenin bossları ölene kadar Kademe saati o kademenin
	## sonunda bekler. (Final Kademe'nin bossları kapıdan sonra gelir, tutulacak bir sonraki kademe yok.)
	if _active_boss_tiers().has(tier) and not spawned_bosses.is_empty():
		_tier_bosses[tier] = spawned_bosses
	if not spawned_bosses.is_empty():
		_play_boss_arrival()
	return spawned_bosses


## Host: yeni doğan yaratığı Main'i HAZIR istemcilere duyurur (bkz. NetworkManager.game_ready_peers - yükleme ekranındaki geri katılan ya da
## lobideki yabancı almaz; geri katılan yakalamayla hepsini birden alır). player_count: host'un o an kullandığı oyuncu sayısı.
func _announce_spawn(enemy: Node, id: String, pos: Vector2, tier: int, is_boss: bool, network_id: int, announce: bool, is_elite: bool) -> void:
	var player_count: int = int(enemy.get_meta("mp_player_count", 0))
	for pid in NetworkManager.game_ready_peers():
		_rpc_client_spawn_creature.rpc_id(int(pid), id, pos, tier, is_boss, network_id, announce, is_elite, player_count)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_catchup_enemy_state(network_id: int, max_hp: float, shield_max: float, invisible: bool) -> void:
	if not NetworkManager._from_host():
		return
	var enemy: Node = NetworkManager.find_enemy_by_net_id(network_id)
	if enemy == null or not is_instance_valid(enemy):
		return
	enemy.max_health = max_hp
	enemy.health = minf(float(enemy.health), max_hp)
	enemy.item_shield_max = shield_max
	enemy.item_shield_hp = minf(float(enemy.item_shield_hp), shield_max)
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	if invisible and enemy.has_method("set_ability_invisible"):
		enemy.set_ability_invisible(true)


@rpc("any_peer", "call_remote", "reliable")
## announce: boss sesi çalsın mı - sonradan katılan oyuncuya hâlâ yaşayan bossları gönderen yakalama (catch-up) false geçer.
## is_elite: host bu yaratığı elit seçti (bkz. ELİT YARATIK bloğu) - istemci de AYNI _apply_elite'i çağırır.
func _rpc_client_spawn_creature(id: String, pos: Vector2, tier: int, is_boss: bool, network_id: int, announce: bool = false, is_elite: bool = false, player_count: int = 0) -> void:
	if not NetworkManager._from_host():
		return
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return
	if is_boss and announce:
		EventSfx.play(get_tree(), &"boss")
		CameraShakeScript.add_limited("boss_spawn", 0.45, 3.0) ## 13 bossun RPC'leri tek sarsıntı (host'ta aynı anahtar)
	if is_boss:
		enemy.add_to_group("boss")
		_setup_boss_enemy(enemy, id, tier, player_count)
	elif LIMB_IDS.has(id):
		return ## uzuv: kurulumu sahnede + worm_setup/worm_pose olaylarıyla (çarpan/kalkan/ödül yok)
	elif SUMMON_STATS.has(id):
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy, player_count)
		_apply_summon_stats(enemy, SUMMON_STATS[id])
	else:
		_apply_base_stats(enemy, pool_stats(id, tier, is_elite)) ## host (_spawn_wave_member) ile AYNI hesaplanan taban
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy, player_count)
		if is_elite:
			_apply_elite(enemy)


## Boss kurulumu - host (_spawn_boss_group) ve istemci (_rpc_client_spawn_creature) AYNI işlevi çağırır (iki ayrı kopya, biri unutulursa istemci
## bossu farklı statla doğardı). Sıra: boss statı -> kalkan -> global çarpanlar -> (varsa) elle belirlenmiş nihai stat -> çubuk (çubuk SON, güncel canı okusun).
## player_count: istemci doğuşunda host'un oyuncu sayısı (0 = kendin hesapla, bkz. _apply_global_buff).
func _setup_boss_enemy(enemy: Node, id: String, tier: int, player_count: int = 0) -> void:
	var fixed: Dictionary = boss_fixed_stats(id, tier) ## kademe yuvasına göre (K5 / K10), bkz. BOSS_SLOT_STATS
	enemy.set_meta("boss_id", id) ## boss müziği parça seçimi (boss_music.gd)
	enemy.set_meta("boss_damage_mult", boss_slot_damage_mult(id, tier)) ## özel saldırı sabitleri (boss betikleri) bunu çarpar
	BalanceLogScript.note_boss_spawn(id, player_count if player_count > 0 else _player_count()) ## boss dövüş süresi kaydı (madde 597)
	## Elle statlı bosslarda zincir referans bossun taban statıyla çalışır: ödül (altın/XP) o referansa eşit kalır, sağlık/kalkan/hasar aşağıda ezilir.
	var base_stats: Dictionary = boss_base_stats(str(fixed.get("reward_ref", id)), tier)
	if enemy.has_method("apply_boss_stats"):
		enemy.apply_boss_stats(float(base_stats["health"]), float(base_stats["damage"]), float(fixed.get("scale", BOSS_SCALE_MULT)), tier)
	if enemy.has_method("enable_item_shield"):
		enemy.enable_item_shield(BOSS_SHIELD_PROTECTION, BOSS_SHIELD_RATIO)
	# Global güçlendirme - boss stats SONRASI uygulanır
	_apply_global_buff(enemy, player_count)
	if not fixed.is_empty():
		_apply_fixed_boss_stats(enemy, fixed)
		_apply_endless_boss_wave_mult(enemy, tier) ## sonsuz dalga bossu: dalga başına büyür (host ve istemci aynı `tier`i alır)
	_attach_boss_bar(enemy)


## FIXED_BOSS_STATS satırını yaratığa uygular (ödüle dokunmaz). Oyuncu sayısı _apply_global_buff'ın yazdığı "mp_player_count" metasından gelir.
func _apply_fixed_boss_stats(enemy: Node, fixed: Dictionary) -> void:
	var extra_players: int = maxi(0, int(enemy.get_meta("mp_player_count", 1)) - 1)
	var defense_mult: float = 1.0 + float(extra_players) * float(fixed.get("coop_defense", EXTRA_PLAYER_DEFENSE_MULT)) ## madde 868: bossa özel
	enemy.max_health = float(fixed["health"]) * defense_mult
	enemy.health = enemy.max_health
	enemy.item_shield_max = float(fixed["shield"]) * defense_mult
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.shield_protection = float(fixed["protection"])
	enemy.contact_damage = float(fixed["damage"]) * CREATURE_DAMAGE_CUT
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage = float(fixed["damage"]) * CREATURE_DAMAGE_CUT
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


## Sonsuz boss dalgası çarpanı (madde 269): FIXED_BOSS_STATS sayıları katla büyümez, bu yüzden dalga bossunun can/kalkan/temas ve menzilli hasarı
## dalga numarasına göre büyür (EndlessMath.boss_health_mult/boss_damage_mult; kademe bossları ve Final için 1,0). Bossun KENDİ özel saldırı sayıları sabittir.
func _apply_endless_boss_wave_mult(enemy: Node, scale_tier: int) -> void:
	var hp_mult: float = EndlessMathScript.boss_health_mult(scale_tier)
	var dmg_mult: float = EndlessMathScript.boss_damage_mult(scale_tier)
	if hp_mult == 1.0 and dmg_mult == 1.0:
		return
	enemy.max_health *= hp_mult
	enemy.health = enemy.max_health
	enemy.item_shield_max *= hp_mult
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.contact_damage *= dmg_mult
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= dmg_mult
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


## Elit kimliği: normalde ELITE_BY_TIER[kademe]; sonsuz modda kat eliti = haritanın 5 elitinden rastgele (madde 597).
func _pick_elite_id(roster_tier: int) -> String:
	if _run_phase == RunPhase.ENDLESS:
		var all_ids: Array = ELITE_BY_TIER.values()
		return str(all_ids[randi() % all_ids.size()])
	return str(elite_candidates(roster_tier)[0])


## HESAPLANAN TABAN (madde 597, PLAN bölüm 5): yaratık sahnelerindeki taban değerler (10 + 9P) x aile can çarpanı, (3 + 2,2P) x aile hasar çarpanı,
## 2 + 2P formüllerinden üretilmiş (P = güç seviyesi; boss_base_stats ile AYNI formül). ELİT için P = kademe + ELITE_POWER_OFFSET ve aile CAN çarpanı
## en az 1,0 (zayıf aileler [slime/fare/goblin] elit olunca çok sünger kalmasın) -> elit canı kademeyle ARTAR. Sonra kademe ölçeği + make_elite biner.
## `tier` = yaratığın ölçek kademesi (sonsuzda LAST_TIER'da kısılır). SIRADAN yaratık için boş sözlük = SAHNE DEĞERLERİYLE doğar (ana haritanın
## bugünkü dengesi korunur; diğer haritalar için REF_P tablosu Aşama 2'de buraya gelir). Host doğuşu (_spawn_wave_member / spawn_mission_elite) ve
## istemci kurulumu (_rpc_client_spawn_creature) AYNI işlevi çağırır - iki kopya ayrışmasın.
const ELITE_POWER_OFFSET := 2
static func pool_stats(id: String, tier: int, elite: bool) -> Dictionary:
	if not elite:
		return {}
	var power: float = float(mini(maxi(tier, 1), LAST_TIER) + ELITE_POWER_OFFSET)
	var mult: Dictionary = FAMILY_MULT.get(ID_FAMILY.get(id, ""), {"hp": 1.0, "dmg": 1.0})
	return {
		"health": (10.0 + 9.0 * power) * maxf(1.0, float(mult["hp"])),
		"damage": (3.0 + 2.2 * power) * float(mult["dmg"]),
		"xp": 2.0 + 2.0 * power,
	}


## pool_stats sonucunu yaratığa yazar (kademe ölçeğinden ÖNCE çağrılır). Menzilli hasar temas hasarıyla aynı oranda büyür/küçülür.
func _apply_base_stats(enemy: Node, stats: Dictionary) -> void:
	if stats.is_empty():
		return
	if enemy.has_method("_ew_wake"):
		enemy._ew_wake() ## EnemyWorld yolu: uyuyan yaratığa stat yazmadan önce uyandır (CLAUDE.md, madde 267/278)
	var old_contact: float = float(enemy.contact_damage)
	var new_contact: float = float(stats["damage"])
	if enemy.ranged_damage > 0.0 and old_contact > 0.0:
		enemy.ranged_damage *= new_contact / old_contact
	enemy.contact_damage = new_contact
	enemy.max_health = float(stats["health"])
	enemy.health = enemy.max_health
	enemy.xp_value = float(stats["xp"])


## Host'ta (doğumda) ve istemcide (RPC) AYNI kurulum - bkz. enemy.gd make_elite.
func _apply_elite(enemy: Node) -> void:
	if enemy.has_method("make_elite"):
		enemy.make_elite()


## Bir roster kademesinin elit adayı (madde 597): ELITE_BY_TIER'da o kademe varsa onun eliti; yoksa (tek kademe) en yakın ALT elit kademesinin eliti
## (K1 için ilk elit). Rastgele elit isteyen yerler (Ritüeli Boz cezası) bunu kullanır; normal doğuşta elit YALNIZ çift kademede (elite_tier). Saf işlev (testli).
static func elite_candidates(roster_tier: int) -> Array:
	if ELITE_BY_TIER.has(roster_tier):
		return [ELITE_BY_TIER[roster_tier]]
	## Tek kademe (2026-11-13, kullanıcı: "elitler her kademede gelsin"): bir SONRAKİ çift kademenin eliti (K1 iskelet3, K3 zombie3, K5 lich3, K7 ork3, K9 agac3);
	## elit gücü yine kademeyle artar (pool_stats P = kademe + 2). Tablonun ötesindeki kademe en yakın ALT elitine düşer.
	if ELITE_BY_TIER.has(roster_tier + 1):
		return [ELITE_BY_TIER[roster_tier + 1]]
	var tiers: Array = ELITE_BY_TIER.keys()
	tiers.sort()
	var pick: int = int(tiers[0])
	for t in tiers:
		if int(t) <= roster_tier:
			pick = int(t)
	return [ELITE_BY_TIER[pick]]


## Bu kademede normal doğuşla elit çıkar mı: HER kademede (K1..LAST_TIER, kullanıcı 2026-11-13); kimlik elite_candidates'ten.
static func elite_tier(roster_tier: int) -> bool:
	return roster_tier >= 1 and roster_tier <= LAST_TIER


## Elit olarak seçilen doğum hiç gerçekleşmediyse (sahne yüklenemedi vb.) vadeyi geri verir: o kademenin/katın eliti kaybolmasın.
func _unroll_elite(roster_tier: int) -> void:
	if _run_phase == RunPhase.ENDLESS:
		_endless_elite_spawned.erase(_endless_layer)
	else:
		_elite_spawned_tiers.erase(roster_tier)


## Bu sıradan doğum, kademesinin elit yaratığı mı? (host, _spawn_wave_member). Kademe başına en fazla 1 kez true.
func _roll_elite(tier: int) -> bool:
	if not elite_tier(tier) or _elite_spawned_tiers.has(tier):
		return false ## kademe başına en fazla 1 elit (2026-11-13: her kademede; eskiden yalnız çift kademe, madde 597)
	var now: float = _tier_time()
	if not _elite_due_time.has(tier):
		var latest: float = float(tier) * tier_duration - ELITE_END_MARGIN
		if _active_boss_tiers().has(tier):
			latest = minf(latest, float(tier - 1) * tier_duration + 0.5 * tier_duration) ## boss kademesinde elit ilk yarıda, boss sonda
		_elite_due_time[tier] = minf(now + randf_range(ELITE_WINDOW_MIN, ELITE_WINDOW_MAX) * tier_duration, latest)
	if now + _elite_lookahead < float(_elite_due_time[tier]):
		return false
	_elite_spawned_tiers[tier] = true
	return true


## ==============================================================================
## ZAFER + SONSUZ MOD işlevleri (bkz. sınıf başındaki "ZAFER + SONSUZ MOD" bloğu). Hepsi host/tek oyunculu.
## ==============================================================================

## Yeni doğan yaratığın İSTATİSTİK kademesi: normalde roster kademesiyle aynı, sonsuzda 15 + kat.
func _scale_tier_for(roster_tier: int) -> int:
	if _run_phase == RunPhase.ENDLESS:
		return EndlessMathScript.scale_tier(_endless_layer)
	return roster_tier


## Normalde Kademe başına 1 elit (_roll_elite), sonsuzda KAT başına 1 elit.
func _roll_elite_for(roster_tier: int) -> bool:
	if _run_phase == RunPhase.ENDLESS:
		return _roll_endless_elite()
	return _roll_elite(roster_tier)


func _roll_endless_elite() -> bool:
	var layer: int = _endless_layer
	if _endless_elite_spawned.has(layer):
		return false
	var elapsed: float = GameManager.game_time - _endless_start_time
	if not _endless_elite_due.has(layer):
		_endless_elite_due[layer] = EndlessMathScript.layer_start_elapsed(layer, tier_duration) \
				+ randf_range(ELITE_WINDOW_MIN, ELITE_WINDOW_MAX) * tier_duration
	if elapsed < float(_endless_elite_due[layer]):
		return false
	_endless_elite_spawned[layer] = true
	return true


## Son bosslardan en son vuranı bilinen (host): PvP zaferini bu oyuncunun takımı alır. Yoksa 0.
func _final_boss_last_attacker() -> int:
	var attacker: int = 0
	for boss in _final_bosses:
		if is_instance_valid(boss) and int(boss.get("last_attacker_peer_id")) > 0:
			attacker = int(boss.get("last_attacker_peer_id"))
	return attacker


## SON kademenin (LAST_TIER) doğan bosslarının HEPSİ öldüyse (ya da silindiyse) zafer. Son boss hiç doğmadıysa (_final_bosses boş) asla tetiklenmez.
func _check_victory() -> void:
	if _run_phase != RunPhase.NORMAL or not _final_spawned or _final_bosses.is_empty():
		return
	for boss in _final_bosses:
		if is_instance_valid(boss) and boss.get("is_dead") != true:
			return
	_begin_victory()


func _begin_victory() -> void:
	_run_phase = RunPhase.VICTORY
	if GameModeScript.is_pvp():
		## 2v2 (plan K1): K10 bossu ölünce oyun biter, son vuruşu yapan takım kazanır; "sonsuza devam" yok (K13).
		var pvp_net: Node = NetworkManager.get_node_or_null("PvpNet")
		if pvp_net != null:
			pvp_net.host_final_boss_killed(_final_boss_last_attacker())
			_rpc_victory_dissolve.rpc()
			return
	NetworkManager.broadcast_victory.rpc(GameManager.game_time) ## herkeste zafer penceresi (main.gd)
	_rpc_victory_dissolve.rpc() ## kalan yaratıklar herkeste ödülsüz kaybolur


## Kalan yaratıkları HER peer kendi kopyasında dağıtır (ödül/öldürme yok, bkz. enemy.gd dismiss_without_reward).
@rpc("any_peer", "call_local", "reliable")
func _rpc_victory_dissolve() -> void:
	if not NetworkManager._from_host():
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_method("dismiss_without_reward"):
			enemy.dismiss_without_reward()


## Host "Sonsuza Devam Et"e basınca (main.gd) çağrılır; zafer evresi dışında ya da istemcide etkisiz. true = başladı.
func begin_endless() -> bool:
	if _run_phase != RunPhase.VICTORY:
		return false
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return false
	_enter_endless()
	return true


## SON boss tanımlı DEĞİLSE (boss tablosunda LAST_TIER yok: test / boşaltılmış harita) zafer penceresi yoktur: Kademe saati LAST_TIER'ı bitirince (host)
## oyun doğrudan sonsuz modda devam eder (eski "Final kapalı" davranışı). Yaratık doğumu kesilmez (kapı/bekleme yok).
func _check_auto_endless() -> void:
	if _run_phase != RunPhase.NORMAL:
		return
	if _active_boss_tiers().has(LAST_TIER):
		return ## son boss (ölümü zafer) tanımlıysa sonsuz moda yalnız zaferden sonra "Sonsuza Devam Et" ile girilir (madde 597)
	if _tier_time() < float(LAST_TIER) * tier_duration:
		return
	_enter_endless()


func _enter_endless() -> void:
	_run_phase = RunPhase.ENDLESS
	_endless_start_time = GameManager.game_time
	_endless_layer = 1
	_endless_bosses_spawned.clear()
	_endless_elite_due.clear()
	_endless_elite_spawned.clear()
	_clear_wave()
	_elite_lookahead = 0.0
	_spawn_timer = 0.0
	NetworkManager.broadcast_endless_started.rpc() ## herkeste pencere kapanır + Kat 1 bildirimi


## Kat saati: sonsuz moddan beri geçen oyun saati / tier_duration. Yeni kat herkese duyurulur.
func _process_endless() -> void:
	if _run_phase != RunPhase.ENDLESS:
		return
	var layer: int = EndlessMathScript.layer_for_elapsed(GameManager.game_time - _endless_start_time, tier_duration)
	if layer > _endless_layer:
		_endless_layer = layer
		NetworkManager.broadcast_endless_layer.rpc(layer)


## Boss katlarında (her 3 katta bir) katın %75'inde Final'in havuzundan rastgele bir alt küme doğar; kademe/ölçek o katınki.
## Spawn kapılarının İÇİNDE çağrılır (canlı bir oyuncu dışarıdaysa); doğmadıysa sonraki karede yeniden dener.
func _check_endless_boss_wave() -> void:
	if not GameManager.endless_has_boss_waves():
		return
	if _run_phase != RunPhase.ENDLESS or _endless_bosses_spawned.has(_endless_layer):
		return
	if not EndlessMathScript.is_boss_wave_layer(_endless_layer):
		return
	var elapsed: float = GameManager.game_time - _endless_start_time
	if elapsed < EndlessMathScript.boss_trigger_elapsed(_endless_layer, tier_duration):
		return
	## Dalga HARİTANIN KENDİ bosslarından kurulur (madde 597: ana harita = Minotaur + Üç Kardeş [2026-11-14, eskiden Wendigo]; eski 6'lı genel havuz ve 13'lü FINAL_CREATURES kalktı).
	## Boyut hâlâ EndlessMath.pool_wave_size ile büyür ama havuzdan fazlası seçilemez (haritada 2 boss varsa en çok 2: ek zorluk can/hasar çarpanlarından gelir).
	## Üç Kardeş TEK boss: seçimden önce havuzda tek girişe indirilir (2026-11-16 düzeltmesi - eskiden 3 ayrı giriş sayılıyordu, "2 boss"
	## seçimi iki kardeşe denk gelince dalga yalnız üçlüden = 1 bosstan oluşuyordu). with_whole_trio aşağıda üçünü geri açar.
	var pool: Array = _collapse_trio(_endless_wave_pool())
	var ids: Array = EndlessMathScript.pick_wave_ids(pool, clampi(EndlessMathScript.pool_wave_size(_endless_layer), 1, pool.size()))
	ids = with_whole_trio(ids)
	var spawned: Array = _spawn_boss_group(ids, EndlessMathScript.scale_tier(_endless_layer))
	if not spawned.is_empty():
		_endless_bosses_spawned[_endless_layer] = true


## ÜÇ KARDEŞ tek bosstur: listede bir kardeş varsa üçü birden doğar (sonsuz dalga alt küme seçse bile; sıra korunur, eksikler sona).
static func with_whole_trio(ids: Array) -> Array:
	var trio: Array = preload("res://scripts/boss_bar_art.gd").TRIO_IDS
	var out: Array = ids.duplicate()
	for id in ids:
		if trio.has(id):
			for t in trio:
				if not out.has(t):
					out.append(t)
			break
	return out


## Havuzdaki Üç Kardeş üyelerini tek girişe (ilk görülen kardeş) indirir; sıra korunur.
static func _collapse_trio(pool: Array) -> Array:
	var trio: Array = preload("res://scripts/boss_bar_art.gd").TRIO_IDS
	var out: Array = []
	var trio_in: bool = false
	for id in pool:
		if trio.has(id):
			if trio_in:
				continue
			trio_in = true
		out.append(id)
	return out


## Sonsuz boss dalgasının havuzu: etkin haritanın kademe bossları (benzersiz); tablo boşsa genel EndlessMath.WAVE_POOL.
func _endless_wave_pool() -> Array:
	var out: Array = []
	var table: Dictionary = _active_boss_tiers()
	for tier in table.keys():
		for id in table[tier]:
			if not out.has(id):
				out.append(id)
	return out if not out.is_empty() else EndlessMathScript.WAVE_POOL.duplicate()


## Test/HUD için salt-okunur durum.
func get_run_phase() -> int:
	return _run_phase


func get_endless_layer() -> int:
	return _endless_layer


## Boss/Final Kademe encounters get a PERMANENTLY visible health+shield bar
## above their head - artık her yaratığın KENDİ can/kalkan çubuğu var (bkz.
## enemy.gd _create_overhead_bar, kullanıcı isteği: "hasar alan yaratığın
## üstünde can ve kalkan barı görünmeli"), bu yüzden burada AYRI bir çubuk
## OLUŞTURULMUYOR - sadece o çubuğu bosslar için kalıcı görünür kılıyoruz
## (normal yaratıklarda çubuk hasarsız 1sn sonra otomatik kayboluyor, bkz.
## OVERHEAD_BAR_HIDE_DELAY - bosslarda bu davranış istenmiyor).
func _attach_boss_bar(enemy: Node) -> void:
	if enemy.has_method("set_overhead_bar_always_visible"):
		enemy.set_overhead_bar_always_visible()


## BOSS MİNYONU doğur (pumpkin_boss.gd çağırır; sadece host/tek oyunculu): `kind` SUMMON_STATS'ta ("kabak1"/"yarasa1"), `boss` çağıran boss. Sıradan yaratık gibi kademe ölçeği + kalkan + global çarpan,
## sonra can/kalkan SUMMON_STATS oranında kısılır, hız çarpanı uygulanır, ödüller küçülür. "summons" grubunda (doğuş tavanını doldurmaz), kademe kapısını tutmaz (spawn_tier yok).
func spawn_summon(kind: String, pos: Vector2, boss: Node) -> Node:
	var stats: Dictionary = SUMMON_STATS.get(kind, {})
	if stats.is_empty():
		return null
	var tier: int = _current_tier()
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(kind, pos, network_id)
	if not enemy:
		return null
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	_apply_summon_stats(enemy, stats)
	enemy.add_to_group("summons")
	enemy.set_meta("summoner", boss)
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		_announce_spawn(enemy, kind, pos, scale_tier, false, network_id, false, false)
	return enemy


## Minyon oranlarını uygular (host spawn_summon + istemci _rpc_client_spawn_creature AYNI işlevi çağırır: iki ayrı kopya olmasın).
func _apply_summon_stats(enemy: Node, stats: Dictionary) -> void:
	var hp: float = float(stats["hp"])
	enemy.max_health *= hp
	enemy.health = enemy.max_health
	enemy.item_shield_max *= hp
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.speed *= float(stats["speed"])
	var dmg_mult: float = float(stats.get("damage", 1.0))
	if dmg_mult != 1.0:
		enemy.contact_damage *= dmg_mult
		if enemy.ranged_damage > 0.0:
			enemy.ranged_damage *= dmg_mult
	var reward: float = float(stats["reward"])
	enemy.xp_value *= reward
	enemy.gold_chance *= reward
	if enemy.has_signal("health_changed"):
		enemy.health_changed.emit(enemy.health, enemy.max_health)
		enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


## KENAR BEKÇİSİ doğur (guard_camps.gd çağırır; sadece host/tekli): _spawn_wave_member ile AYNI kurulum (kademe ölçeği, kalkan, global çarpan, istemcilere yayın),
## fark: konum verilir, "guards" grubuna girer, "spawn_tier" meta'sı YOK (kademe kapısı ve kapı hızlandırması onları saymaz). Elit olmaz. Dönüş: yaratık ya da null.
## tiers_ahead (guard_camps.gd "ahead"): bekçi o anki kademenin bu kadar kademe ÖTESİNİN rosterinden (LAST_TIER'da kısılır) doğar ve O KADEMENİN statlarıyla/kalkanıyla güçlenir
## (sağ alt tehlikeli bölge: sonraki kademeden yaratıklar da var).
func spawn_guard(pos: Vector2, tiers_ahead: int = 0) -> Node:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	tier = mini(tier + maxi(tiers_ahead, 0), LAST_TIER)
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return null
	var scale_tier: int = _scale_tier_for(tier)
	var id: String = roster[randi() % roster.size()]
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	enemy.add_to_group("guards")
	enemy.set_meta("guard", true)
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		_announce_spawn(enemy, id, pos, scale_tier, false, network_id, false, false)
	return enemy


## ZİNDAN SAKİNİ (madde 373, guard_camps.gd zindan kampları): verilen türden yaratık, o anki kademenin (+ tiers_ahead) ölçeğinde. Bekçi gibi
## "guards" grubunda (doğuş tavanını doldurmaz, kademe kapısını tutmaz) + "dungeon" metası. elite: avcı (zindanın kovalayan bekçisi).
func spawn_dungeon_creature(id: String, pos: Vector2, tiers_ahead: int = 0, elite: bool = false, dungeon_id: String = "") -> Node:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return null
	if not SCENES.has(id):
		return null
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	tier = mini(tier + maxi(tiers_ahead, 0), LAST_TIER)
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	if elite:
		_apply_elite(enemy)
	enemy.add_to_group("guards")
	enemy.set_meta("guard", true)
	enemy.set_meta("dungeon", dungeon_id)
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		_announce_spawn(enemy, id, pos, scale_tier, false, network_id, false, elite)
	return enemy


## EV KUŞATMACISI (madde 313, house_siege.gd): o anki kademenin normal yaratığı, verilen noktada (evin çevresi). Normal doğuş gibi kademe
## kapısını tutar (spawn_tier) ve istemcilere duyurulur; "besiegers" grubunda (davranışı house_siege.gd: oyuncular içerideyken uykuda
## duvar dibinde dolanır, dışarıda oyuncu görünce normal yaratık). Yalnız host/tekli oyun.
func spawn_besieger(pos: Vector2) -> Node:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return null
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return null
	var id: String = roster[randi() % roster.size()]
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	enemy.add_to_group("besiegers")
	if NetworkManager.is_multiplayer_active:
		_announce_spawn(enemy, id, pos, tier, false, network_id, false, false)
	return enemy


func _spawn_creature(id: String, pos: Vector2, network_id: int = 0) -> Node:
	var scene: PackedScene = SCENES.get(id)
	if not scene:
		return null
	var enemy = scene.instantiate()
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = pos
	if network_id > 0:
		enemy.set_meta("network_enemy_id", network_id)
		NetworkManager.register_enemy_net_id(enemy, network_id) ## O(1) arama - bkz. NetworkManager._enemies_by_net_id
	## Kullanıcı isteği: "oyundan çıkmış biri ... oyundaki son haliyle oyuna
	## katılmalı" - sonradan katılan bir oyuncuya hâlâ hayatta olan
	## yaratıkları "yakalama" (catch-up) yayınıyla göstermek için (bkz.
	## _on_peer_needs_game_catchup) hangi tür olduğu burada saklanıyor.
	enemy.set_meta("creature_id", id)
	return enemy


## Debug menüsü (bkz. debug_menu.gd/scripts/game_manager.gd debug_mode_unlocked notu) -
## "istediğimiz yaratığı istediğimiz kadar spawnlama" isteği. _spawn_wave_member()'nin AYNI
## kurulum adımlarını (tier scaling/kalkan/global güçlendirme/istemcilere yayın) izler, tek
## fark rastgele rota/kademe yerine ELLE seçilen id/tier ve rastgele bir kademe anchor'ı yerine
## oyuncunun (ya da verilen konumun) etrafında doğması. Host-authoritative (bkz. enemy_spawner.gd
## dosya başı "sadece host" deseni) - bir İSTEMCİ bunu çağırırsa (çok oyunculu, host değilse)
## hiçbir şey olmaz, host'un kendi debug menüsünden çağırması gerekir.
## Madde 731 (test haritası, kullanıcı: "bosslar dahil, üç kardeşler bossunda üç kardeş de doğmalı, ayrıntıları gözden kaçırma"):
##  - ÜÇ KARDEŞ tek bosstur: hangi kardeş istenirse istensin ÜÇÜ birlikte, ayrı yönlerden doğar (adet yok sayılır; sahada kardeş varken yeni üçlü
##    doğmaz - kardeşlerin öfke / imza devri ve ortak 3 parçalı bar tek üçlüye göre, iki üçlü birbirini öfkelendirirdi).
##  - Gece bossu (Banshee) oyundaki gibi gece kilidini ister (saat hızla derin geceye akar, boss ölünce kilit kendiliğinden açılır).
##  - Boss doğunca host'ta da boss sesi + kamera sarsıntısı (istemciler RPC'nin announce'uyla zaten çalıyordu).
##  - Doğuş noktası engelsiz zeminde (su / bina / ağaç / duvar; zindanda ulaşılamayan cep değil) - eskiden düz halka noktasıydı, ağaç içine düşebiliyordu.
##  - Boss minyonları (SUMMON_STATS: kabak / yarasa / filiz) host'ta da minyon oranlarını alır (istemci kopyası _rpc_client_spawn_creature'da zaten alıyordu).
## Dönüş: doğan yaratık sayısı (Üç Kardeş = 3). Ret nedeni `debug_last_error`da (debug menüsünün durum satırı).
var debug_last_error: String = ""


func debug_spawn_creature(id: String, tier: int, count: int, around_pos: Vector2) -> int:
	debug_last_error = ""
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		debug_last_error = "Sadece host yaratık doğurabilir."
		return 0
	if not SCENES.has(id):
		debug_last_error = "Bilinmeyen yaratık: %s" % id
		return 0
	if debug_trio_ids().has(id):
		return _debug_spawn_trio(tier, around_pos)
	var is_boss: bool = FIXED_BOSS_STATS.has(id)
	if is_boss and needs_night([id]):
		_night_ready_for_boss() ## gece kilidini ister (dönüşü önemsiz: boss hemen doğar, gece birkaç saniyede gelir)
	var spawned := 0
	for i in range(max(1, count)):
		var spawn_pos: Vector2 = debug_spawn_spot(around_pos, is_boss)
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		if LIMB_IDS.has(id):
			## Debug: tek başına (bosssuz) uzuv - türü rastgele, kader = parçalanma.
			if NetworkManager.is_multiplayer_active:
				_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
			enemy.begin_limb(null, randi() % 2, 0, 14.0)
			spawned += 1
			continue
		if is_boss:
			## Yeni bosslar (Minotaur...) debug menüsünden GERÇEK boss olarak doğar: sabit statlar, boss barı, hücumlar test edilebilsin.
			enemy.add_to_group("boss")
			_setup_boss_enemy(enemy, id, tier)
			if NetworkManager.is_multiplayer_active:
				_announce_spawn(enemy, id, spawn_pos, tier, true, network_id, true, false)
			spawned += 1
			continue
		if SUMMON_STATS.has(id):
			## Boss minyonu tek başına (sahibi yok): spawn_summon ile AYNI kurulum - istemci kopyası da minyon oranlarını alır.
			if enemy.has_method("apply_tier_scaling"):
				enemy.apply_tier_scaling(tier)
			_enable_regular_shield(enemy, tier)
			_apply_global_buff(enemy)
			_apply_summon_stats(enemy, SUMMON_STATS[id])
			enemy.add_to_group("summons")
			if NetworkManager.is_multiplayer_active:
				_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
			spawned += 1
			continue
		enemy.set_meta("spawn_tier", tier)
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy)
		if NetworkManager.is_multiplayer_active:
			_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
		spawned += 1
	if is_boss and spawned > 0:
		_play_boss_arrival()
	return spawned


## ÜÇ KARDEŞ kimlikleri (bar sırası; kardes_boss.gd TRIO_IDS ile aynı).
static func debug_trio_ids() -> Array:
	return preload("res://scripts/boss_bar_art.gd").TRIO_IDS


## Sahada canlı bir kardeş var mı (debug: ikinci üçlü doğmasın).
func debug_trio_alive() -> bool:
	return not _living_bosses_of(debug_trio_ids()).is_empty()


## Üç kardeş birlikte: oyuncunun çevresinde 120 derece aralıklı üç yönden (normal K10 doğuşunda da üçü ayrı noktalardan gelir).
func _debug_spawn_trio(tier: int, around_pos: Vector2) -> int:
	if debug_trio_alive():
		debug_last_error = "Üç Kardeş zaten sahada - önce 'Sahayı temizle' ya da hepsini öldür."
		return 0
	var ids: Array = debug_trio_ids()
	var base_angle: float = randf() * TAU
	var spawned := 0
	for i in range(ids.size()):
		var id: String = str(ids[i])
		var spawn_pos: Vector2 = debug_spawn_spot(around_pos, true, base_angle + TAU * float(i) / float(ids.size()))
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		enemy.add_to_group("boss")
		_setup_boss_enemy(enemy, id, tier)
		if NetworkManager.is_multiplayer_active:
			_announce_spawn(enemy, id, spawn_pos, tier, true, network_id, true, false)
		spawned += 1
	if spawned > 0:
		_play_boss_arrival()
	if spawned < ids.size():
		debug_last_error = "Üç Kardeş'ten yalnız %d kardeş doğabildi." % spawned
	return spawned


## Debug doğuş noktası: `center` çevresinde engelsiz zemin (GameManager su / bina / ağaç / duvar kuralları; zindan haritasında ulaşılabilir hücre).
## Boss biraz daha uzağa (160-260 px: büyük gövde oyuncunun dibinde belirmesin). `angle` verilirse o yönün çevresinde aranır (Üç Kardeş).
## Engelsiz nokta bulunamazsa son aday döner (eski davranış).
func debug_spawn_spot(center: Vector2, is_boss: bool, angle: float = NAN) -> Vector2:
	var lo: float = 160.0 if is_boss else 60.0
	var hi: float = 260.0 if is_boss else 220.0
	var pos: Vector2 = center
	for attempt in range(16):
		var a: float = randf() * TAU if is_nan(angle) else angle + randf_range(-0.45, 0.45) * (1.0 + float(attempt) * 0.2)
		pos = center + Vector2.from_angle(a) * randf_range(lo, hi)
		if not _spawn_point_invalid(pos) and not GameManager.is_position_blocked_by_walls(pos):
			return pos
	return pos


## Boss geldi: ses + kamera sarsıntısı (normal kademe bossu ve debug doğuşu ortak).
func _play_boss_arrival() -> void:
	EventSfx.play(get_tree(), &"boss")
	CameraShakeScript.add_limited("boss_spawn", 0.45, 3.0) ## kamera sarsıntısı: boss geldi (bkz. camera_shake.gd)


## Debug menüsü "Sahayı temizle": sahadaki BÜTÜN yaratıklar (bosslar, minyonlar, uzuvlar dahil) her peer'de ödülsüz kaybolur - zaferdeki dağılmayla
## aynı yol (enemy.gd dismiss_without_reward: öldürme / ödül / drop yok). Yalnız host / tek oyunculu. Dönüş: kaldırılan yaratık sayısı (host'taki).
func debug_clear_creatures() -> int:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		debug_last_error = "Sadece host sahayı temizleyebilir."
		return 0
	var n := 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.get("is_dead") != true and enemy.has_method("dismiss_without_reward"):
			n += 1
	_clear_wave() ## bekleyen dalga kümesi temizlenen sahaya hemen dolmasın
	_rpc_victory_dissolve.rpc()
	return n


## "Alanı Güvenceye Al" görevi (bkz. world_event_manager.gd SECURE_WAVE_*): görev bölgesinde oyuncu
## varken bölgenin kenarından, O ANKİ kademenin rosterinden ek yaratık dalgası. Normal akış (yaratıklar
## oyuncunun çevresinde, kademe kapısıyla seyrek doğar) 3 dakikada 300 öldürmeye yetmiyordu. Host-only,
## _spawn_wave_member ile AYNI kurulum (kademe ölçekleme/kalkan/global güç/istemcilere yayın) ve
## AYNI yaratık tavanı - tavan doluysa bu dalga da doğmaz.
func spawn_mission_wave(center: Vector2, ring_radius: float, count: int) -> int:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return 0
	if _run_phase == RunPhase.VICTORY: ## zafer penceresi açıkken yaratık yok (bkz. ZAFER + SONSUZ MOD bloğu)
		return 0
	var tier: int = max(1, _current_tier())
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return 0
	var scale_tier: int = _scale_tier_for(tier) ## sonsuzda görev dalgası da o katın ölçeğinde
	var spawned := 0
	for i in range(count):
		if _regular_enemy_count() >= _scaled_enemy_cap():
			break
		var id: String = roster[randi() % roster.size()]
		var spawn_pos: Vector2 = _mission_wave_spot(center, ring_radius)
		if spawn_pos == Vector2.INF:
			continue
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		enemy.set_meta("spawn_tier", tier)
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(scale_tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy)
		if NetworkManager.is_multiplayer_active:
			_announce_spawn(enemy, id, spawn_pos, scale_tier, false, network_id, false, false)
		spawned += 1
	return spawned


## Görev dalgası doğuş noktası (madde 496): halka üzerinde birkaç açı dener; engelde (duvar / su / nesne - ayak kuralıyla) ya da zindan
## haritasında doğuştan ulaşılamayan (duvar arkası cep) noktada doğurmaz. Bulunamazsa Vector2.INF.
const MissionSpotsScript := preload("res://scripts/mission_spots.gd")

func _mission_wave_spot(center: Vector2, ring_radius: float) -> Vector2:
	## Dört Köşe adası (madde 813): görev dalgası / ritüel eliti de denizden gelir (görev bölgesine en yakın denizden yürür)
	if MapProfilesScript.creatures_from_sea():
		return sea_spawn_point(center, ring_radius, ring_radius + 320.0)
	var dungeon: bool = MissionSpotsScript.active()
	for _try in range(5):
		var angle: float = randf() * TAU
		var r: float = ring_radius * (1.0 if _try < 3 else 0.6)
		var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * r
		if GameManager.is_position_blocked_by_terrain(p) or GameManager.is_position_blocked_by_walls(p):
			continue
		if dungeon and not MissionSpotsScript.is_reachable_world(p):
			continue
		return p
	return Vector2.INF


## RİTÜELİ BOZ cezası (madde 496, world_event_manager.gd): ritüel tamamlanınca heykelin dibinde o anki kademenin elit adaylarından biri
## (normal elitle aynı kurulum: kademe ölçeği, kalkan, oyuncu çarpanı, make_elite; kademenin "tek elit" hakkını YEMEZ). Host/tekli.
func spawn_mission_elite(pos: Vector2) -> Node:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return null
	if _run_phase == RunPhase.VICTORY:
		return null
	var tier: int = maxi(1, _current_tier())
	var pool: Array = elite_candidates(tier).filter(func(cid: String) -> bool: return SCENES.has(cid))
	if pool.is_empty():
		return null
	var spot: Vector2 = _mission_wave_spot(pos, 40.0)
	if spot == Vector2.INF:
		spot = pos
	var id: String = pool[randi() % pool.size()]
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, spot, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	_apply_base_stats(enemy, pool_stats(id, scale_tier, true))
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	_apply_elite(enemy)
	enemy.set_meta(&"mission_elite", true) ## enemy.gd _drop_chest / _drop_weapon_shards: garanti elit sandık + elit parçacığı yok (ceza, ödül değil)
	if NetworkManager.is_multiplayer_active:
		_announce_spawn(enemy, id, spot, scale_tier, false, network_id, false, true)
	return enemy


## Debug menüsündeki yaratık seçici listesi için - SCENES'in kendisi (const preload'lu Dictionary)
## dışarıdan doğrudan da okunabilir ama isimlendirilmiş bir erişim daha temiz.
func get_debug_creature_ids() -> Array:
	return SCENES.keys()


## Debug menüsü: boss kimlikleri (gerçek boss kurulumuyla doğanlar = FIXED_BOSS_STATS; Üç Kardeş üç kimlik, menü tek düğme gösterir).
static func debug_boss_ids() -> Array:
	return FIXED_BOSS_STATS.keys()


## Bossun OYUNDA doğduğu kademe (ana haritanın + her haritanın kademe boss tablosu, ilk bulunan). Debug menüsü boss seçilince kademeyi buna
## ayarlar: yuva can/kalkanı ve hasar çarpanı (BOSS_SLOT_STATS / boss_slot_damage_mult) oyundakiyle aynı çıksın. Tabloda yoksa BOSS_HOME_TIER, o da yoksa 1.
static func debug_boss_tier(id: String) -> int:
	var tables: Array = [NEW_BOSS_TIERS]
	for map_id: String in MapProfilesScript.ids():
		tables.append(boss_tiers_for_map(map_id))
	for t: Dictionary in tables:
		for tier in t.keys():
			if (t[tier] as Array).has(id):
				return int(tier)
	return int(BOSS_HOME_TIER.get(id, 1))


var _sync_enemy_map: Dictionary = {}
var _sync_enemy_map_frame: int = -1


@rpc("any_peer", "call_remote", "unreliable")
func _sync_enemy_positions(tick: int, data: PackedByteArray) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	## Sadece host'tan gelen düşman konumu senkronizasyonu kabul edilir.
	if sender_id != 0 and sender_id != NetworkManager._host_peer_id():
		return
	## Güvenilmez kanalda paketler sırasız gelebilir: eski turun paketi yeni konumun üstüne yazılıp yaratığı geri sıçratmasın.
	if EnemySyncCodecScript.is_stale(tick, _enemy_sync_last_tick):
		return
	var tick_diff: int = (tick - _enemy_sync_last_tick) & 0xFFFF
	if _enemy_sync_last_tick < 0 or (tick_diff > 0 and tick_diff <= 0x8000):
		_enemy_sync_last_tick = tick
	var enemy_states: Array = EnemySyncCodecScript.decode(data)["states"]
	
	# Hızlı erişim için mevcut düşmanları bir dictionary'ye indeksle - durum artık küçük paketler halinde geldiği için
	# (bkz. ENEMY_SYNC_BATCH) aynı karede gelen paketler bu indeksi paylaşır.
	var frame: int = Engine.get_process_frames()
	if frame != _sync_enemy_map_frame:
		_sync_enemy_map_frame = frame
		_sync_enemy_map.clear()
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy):
				var nid: int = int(enemy.get_meta("network_enemy_id", 0))
				if nid > 0:
					_sync_enemy_map[nid] = enemy
	var enemy_map: Dictionary = _sync_enemy_map

	for state: Array in enemy_states:
		if state.size() < 2:
			continue
		var network_id: int = int(state[0])
		var enemy: Node = enemy_map.get(network_id, null)
		if enemy and is_instance_valid(enemy) and enemy.has_method("update_network_state"):
			var net_pos: Vector2 = state[1] as Vector2
			var net_dead: bool = state.size() > 2 and state[2] == true
			var net_health: float = state[3] as float if state.size() > 3 else -1.0
			var net_shield: float = state[4] as float if state.size() > 4 else -1.0
			var net_raging: bool = state.size() > 5 and state[5] == true
			var net_chill: int = int(state[6]) if state.size() > 6 else 0
			var net_attacker_id: int = int(state[7]) if state.size() > 7 else 0
			enemy.update_network_state(net_pos, net_dead, net_health, net_shield, net_raging, net_chill, net_attacker_id)


## BATIK NEKROPOL "ÇOK AZ YARATIK" (2026-11-14, kullanıcı: "yaratık az spawnlanıyor, çok sıkıcı"): normal doğuş yalnız GameManager.is_position_blocked_by_terrain'e
## bakıyordu - zindan haritasında bu yalnız DUVAR hücresini eler; HARİTA DIŞI (halka noktalarının %17'si), su (%4) ve nesne (%1) hücresi "boş" görünüyordu.
## Sonuç: doğuşların ~üçte biri oyuncuya hiç ulaşamayacak yere (haritanın dışı / sarnıç suyu / lahit) düşüp tavanı (cap) dolduruyor, gerçek akış %30-50 düşüyordu.
## Görev dalgası (_mission_wave_spot, madde 496) bunu zaten çözmüştü; normal doğuş, pusu noktası ve takılı yaratık kurtarma aynı kuralı kullanır.
## Ana haritada / açık hava haritalarında MissionSpots.active() false -> davranış birebir aynı.
const DUNGEON_SPAWN_ATTEMPTS := 24
var _spawn_rng := RandomNumberGenerator.new()


func _spawn_point_invalid(p: Vector2) -> bool:
	if MapProfilesScript.creatures_from_sea():
		return not sea_spawn_ok(p)
	if GameManager.is_position_blocked_by_terrain(p):
		return true
	return MissionSpotsScript.active() and not MissionSpotsScript.is_reachable_world(p)


## DENİZDEN GELEN YARATIKLAR (Dört Köşe adası, madde 813; kullanıcı: "adanın ortasında ana haritadaki ev olsun, yaratıklar sudan yürüyerek
## gelsinler"): doğuş YALNIZ açık denizde - Su hücresi, kıyı karosu ("Su ayrıntılar 2") değil, orman / görünmez engel (oyun alanı dışı,
## adacık) değil. Deniz yaratıklara yürünür (terrain_collision.gd _water_cells), yaratık adaya sudan yürüyerek çıkar.
func sea_spawn_ok(p: Vector2) -> bool:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	if harita == null:
		return false
	var su := harita.get_node_or_null("Su/Su") as TileMapLayer
	var kiyi := harita.get_node_or_null("Su/Su ayrıntılar 2") as TileMapLayer
	var orman := harita.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	if su == null:
		return false
	var c: Vector2i = su.local_to_map(su.to_local(p))
	if su.get_cell_source_id(c) == -1:
		return false
	if kiyi != null and kiyi.get_cell_source_id(kiyi.local_to_map(kiyi.to_local(p))) != -1:
		return false
	## rıhtım güvertesi (madde 867, "Köprü/Köprü alt"): altında Su karosu var ama yaratık iskelenin üstünde doğmasın
	var kopru := harita.get_node_or_null("Köprü/Köprü alt") as TileMapLayer
	if kopru != null and kopru.get_cell_source_id(kopru.local_to_map(kopru.to_local(p))) != -1:
		return false
	return orman == null or orman.get_cell_source_id(orman.local_to_map(orman.to_local(p))) == -1


## Denizde, center'a uzaklığı [lo, hi] olan rastgele bir doğuş noktası; o bantta yoksa center'a EN YAKIN deniz noktası (ada ortasındaki ev ->
## en yakın kıyının açığı). Adaylar haritanın deniz hücrelerinden bir kez çıkarılır (Su katmanı değişince yeniden). Hiç yoksa Vector2.INF.
var _sea_cells_layer_id: int = 0
var _sea_points: PackedVector2Array = PackedVector2Array()


func sea_spawn_point(center: Vector2, lo: float, hi: float) -> Vector2:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	var su := harita.get_node_or_null("Su/Su") as TileMapLayer if harita != null else null
	if su == null:
		return Vector2.INF
	if su.get_instance_id() != _sea_cells_layer_id:
		_sea_cells_layer_id = su.get_instance_id()
		_sea_points = PackedVector2Array()
		for c: Vector2i in su.get_used_cells():
			var w: Vector2 = su.to_global(su.map_to_local(c))
			if sea_spawn_ok(w):
				_sea_points.append(w)
	if _sea_points.is_empty():
		return Vector2.INF
	var band: PackedVector2Array = PackedVector2Array()
	var best: Vector2 = Vector2.INF
	var best_d: float = INF
	for w: Vector2 in _sea_points:
		var d: float = w.distance_to(center)
		if d >= lo and d <= hi:
			band.append(w)
		elif d < best_d:
			best_d = d
			best = w
	if not band.is_empty():
		return band[randi() % band.size()] + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	## bant boş (oyuncu adanın ortasında, deniz uzakta): en yakın denizin 120 px içindekilerden biri (hep aynı hücre olmasın)
	var near: PackedVector2Array = PackedVector2Array()
	for w: Vector2 in _sea_points:
		if w.distance_to(center) <= best_d + 120.0:
			near.append(w)
	return near[randi() % near.size()] if not near.is_empty() else best


## Kullanıcı isteği: "haritamdaki 'su' ve 'ev' layerlarını collisionshape
## olarak atar mısın... yaratıklar orada spawnlanamaz" - bkz. GameManager.
## is_position_blocked_by_terrain. Su/ev üstüne düşen adaylar reddedilip
## yeniden denenir (halka üzerinde rastgele en fazla 10 deneme) - oyuncunun
## etrafındaki halkanın TAMAMI su/ev olması aşırı nadir bir durum olduğu
## için 10 deneme pratikte hep temiz bir nokta bulur; bulunamazsa (uç durum)
## son denenen konum kullanılır.
func _random_spawn_position(center: Vector2, is_boss: bool = false, bias_dir: Vector2 = Vector2.ZERO) -> Vector2:
	var pos: Vector2 = center
	var dungeon_map: bool = MissionSpotsScript.active()
	## Zindan haritasında halka noktalarının yalnız ~%45'i ulaşılabilir zemin (duvarlar + harita dışı + su): 10 deneme dar semtte yetmiyor.
	for _attempt in range(DUNGEON_SPAWN_ATTEMPTS if dungeon_map else 10):
		var angle: float
		if bias_dir != Vector2.ZERO and randf() < DIRECTIONAL_SPAWN_CHANCE:
			var half_arc: float = deg_to_rad(DIRECTIONAL_SPAWN_ARC_DEG) * 0.5
			angle = bias_dir.angle() + randf_range(-half_arc, half_arc)
		else:
			angle = randf() * TAU
		var dist: float = randf_range(min_spawn_distance, max_spawn_distance)
		if is_boss:
			dist += 120.0
		pos = center + Vector2(cos(angle), sin(angle)) * dist
		## PvPvE takım üssü (madde 607): doğuş noktası hiçbir üssün yakınına düşmez (co-op'ta üs yok, sorgu hep false).
		if not _spawn_point_invalid(pos) and not BaseZonesScript.near_any(pos, BASE_SPAWN_MARGIN):
			return pos
	## Dört Köşe adası: halkada deniz yoksa (oyuncu adanın kenarında, halka oyun alanının dışında) bantta / en yakın denizde
	if MapProfilesScript.creatures_from_sea():
		var sea: Vector2 = sea_spawn_point(center, min_spawn_distance, max_spawn_distance + (120.0 if is_boss else 0.0))
		if sea.is_finite():
			return sea
	## Zindan haritasında halkada ulaşılabilir nokta çıkmadıysa (harita kenarı / dar semt): oyuncudan YÜRÜME mesafesiyle ulaşılabilir bir zemin hücresi.
	if dungeon_map:
		var walk: PackedVector2Array = MissionSpotsScript.spots_around(_spawn_rng, center, 1, min_spawn_distance * 0.6, max_spawn_distance + (120.0 if is_boss else 0.0), 8.0, 0.0)
		if not walk.is_empty():
			return walk[0]
	## 10 denemenin hepsi üsse yakın düştüyse (dar zindan / çapa üsse yakın) son nokta üssün payının dışına itilir.
	for bz: Dictionary in BaseZonesScript.active:
		var c: Vector2 = bz["center"]
		var keep: float = BaseZonesScript.radius + BASE_SPAWN_MARGIN
		if pos.distance_to(c) < keep:
			pos = c + ((pos - c).normalized() if pos.distance_squared_to(c) > 1.0 else Vector2.RIGHT) * (keep + 8.0)
	return pos


## Tüm düşmanlara (normal + boss) uygulanan global güçlendirme.
## Kullanıcı isteği: "hasarlarının artışını azaltıp dayanıklılıklarını
## arttıralım, özellikle kalkanlarını" - can/kalkan (savunma) ve hasar artık
## AYRI çarpanlarla büyüyor (bkz. GLOBAL_DEFENSE_BUFF/GLOBAL_DAMAGE_BUFF),
## eskiden tek bir ortak GLOBAL_BUFF kullanılıyordu. Kalkan apply_tier_
## scaling/apply_boss_stats sonrası max_health üzerinden hesaplandığından
## onu da (savunma çarpanıyla) güncelliyoruz.
const EXTRA_PLAYER_DEFENSE_MULT := 0.50
## 2026-11-07 (kullanıcı: "yaratıkların canını ve kalkanını %10 arttır oyuncu başına", tavanın ek oyuncu başı +50 -> +30'a inmesini dengelemek için, madde 435):
## SIRADAN yaratıklar (elitler ve minyonlar dahil, BOSS DEĞİL) ek oyuncu başına can/kalkan çarpanına +0,10 daha alır -> toplam +%60 (2/3/4/5 oyuncu: x1,6/2,2/2,8/3,4).
## Bosslar (is_boss + FIXED_BOSS_STATS) yalnız EXTRA_PLAYER_DEFENSE_MULT (+%50) almaya devam eder; tavan değişikliği onları ilgilendirmiyor.
## 2026-11-09 (kullanıcı: tavan 120 / +45 oyuncu başı olunca "can ve kalkan oranını %5 düşür"): 0,10 -> 0,05 (toplam ek oyuncu başı +%55: 2/3/4/5 oyuncu x1,55/2,1/2,65/3,2).
const EXTRA_PLAYER_CREATURE_DEFENSE_BONUS := 0.05

## Yaratık yetenekleri (kullanıcı isteği 2026-09-24) - statla çözülen aile özellikleri (bosslar dahil, çünkü tüm spawn
## yolları _apply_global_buff'tan geçer):
##  - golem: "çok dayanıklıdır fakat biraz yavaştır (kalkan ve can oranları %30 arttır, hızlarını %20 azalt)"
##  - zombie: "zombilerin canı %30 daha fazla olsun" (sadece can; ölüm asidi enemy.gd die()'da)
##  - rat (2026-09-26): "oyundaki farelerin canını ve kalkanını %30 azalt" -> aynı gün "%30 azaltmayı %50 yapalım" (x0.5;
##    rat1/2/3, normal + boss, host + client)
const FAMILY_TRAITS := {
	"golem": {"health": 1.3, "shield": 1.3, "speed": 0.8},
	"zombie": {"health": 1.3},
	"rat": {"health": 0.5, "shield": 0.5},
}

## player_count: İSTEMCİ doğuşunda host'un o an kullandığı oyuncu sayısı (RPC ile gelir - istemci kendi lobi listesinden saymaz, listeler
## ayrışabilir ve hayalet yabancılar sayıyı şişirirdi); 0 = kendin hesapla (host / tekli). Host sayıyı yaratığa yazar (catch-up için).
func _apply_global_buff(enemy: Node, player_count: int = 0) -> void:
	var counted_players: int = player_count if player_count > 0 else _player_count()
	enemy.set_meta("mp_player_count", counted_players)
	var extra_players: int = max(0, counted_players - 1)
	## Kullanıcı isteği (2026-09-24 denge turu): ekstra oyuncu başına can/kalkan +%30 -> +%50 (her kademede).
	## 2026-11-07: sıradan yaratıklar ek oyuncu başına +%10 daha dayanıklı (bkz. EXTRA_PLAYER_CREATURE_DEFENSE_BONUS); boss aynı +%50.
	var per_player_defense: float = EXTRA_PLAYER_DEFENSE_MULT + (0.0 if enemy.is_boss else EXTRA_PLAYER_CREATURE_DEFENSE_BONUS)
	var multiplayer_defense_mult: float = 1.0 + float(extra_players) * per_player_defense
	var health_shield_mult: float = BOSS_HEALTH_SHIELD_MULT if enemy.is_boss else HEALTH_SHIELD_MULT
	var boss_cut: float = BOSS_CUT_2026_09_25B if enemy.is_boss else 1.0
	var enemy_tier: int = int(enemy.get("_current_tier")) if "_current_tier" in enemy else 0
	var early_cut: float = early_durability_cut(enemy_tier) if (not enemy.is_boss and enemy_tier >= 1) else 1.0
	var dmg_taper: float = tier_damage_mult(enemy_tier, bool(enemy.is_boss))
	var late_cut: float = late_durability_mult(enemy_tier)
	if not enemy.is_boss:
		late_cut *= tier_toughness_mult(enemy_tier) ## 2026-11-15: sıradan + elit yaratık kademeyle dayanıklılaşır (boss ödül hesabı late_cut'ı böler: bossa girmez)
	## Aile özellikleri (bkz. FAMILY_TRAITS) - kalkan çarpanı candan AYRI tutulur (zombide sadece can artar).
	var fam_trait: Dictionary = FAMILY_TRAITS.get(Enemy.family_of_id(str(enemy.get_meta("creature_id", ""))), {})
	var trait_health: float = float(fam_trait.get("health", 1.0))
	var trait_shield: float = float(fam_trait.get("shield", 1.0))
	enemy.speed *= float(fam_trait.get("speed", 1.0))
	var boost: float = 1.0 if enemy.is_boss else CREATURE_STAT_BOOST ## bkz. CREATURE_STAT_BOOST
	enemy.max_health *= GLOBAL_DEFENSE_BUFF * multiplayer_defense_mult * health_shield_mult * trait_health * boss_cut * DURABILITY_CUT_2026_09_26 * early_cut * late_cut * boost
	enemy.health = enemy.max_health
	enemy.contact_damage *= GLOBAL_DAMAGE_BUFF * boss_cut * dmg_taper * boost * CREATURE_DAMAGE_CUT
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= GLOBAL_DAMAGE_BUFF * boss_cut * dmg_taper * boost * CREATURE_DAMAGE_CUT
	# Kalkan zaten max_health * shield_ratio ile hesaplandı; oranı bozmamak
	# için item_shield_max ve item_shield_hp'yi de aynı (savunma) çarpanla
	# büyütüyoruz.
	if enemy.item_shield_max > 0.0:
		## Kalkan zaten (trait'siz) candan türetilmişti: GLOBAL çarpanlar + ailenin KENDİ kalkan çarpanı.
		enemy.item_shield_max *= GLOBAL_DEFENSE_BUFF * multiplayer_defense_mult * health_shield_mult * trait_shield * boss_cut * DURABILITY_CUT_2026_09_26 * early_cut * late_cut * boost
		enemy.item_shield_hp = enemy.item_shield_max
		enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	## #26: altın düşme ihtimalini/miktarını her yaratığın kendi sahne
	## değerinin ÜSTÜNE tek bir global çarpanla arttır (bkz. yukarıdaki
	## GOLD_DROP_CHANCE_MULT/GOLD_DROP_AMOUNT_MULT notu).
	enemy.gold_chance = clamp(enemy.gold_chance * GOLD_DROP_CHANCE_MULT, 0.0, 1.0)
	enemy.gold_min = max(1, int(round(enemy.gold_min * GOLD_DROP_AMOUNT_MULT)))
	enemy.gold_max = max(enemy.gold_min, int(round(enemy.gold_max * GOLD_DROP_AMOUNT_MULT)))
	## DÜZELTME (kullanıcı bildirimi: "bosslar az altın ve exp düşürüyor daha
	## çok düşürmeliler"): bosslarda ödül (xp_value/gold_min/gold_max)
	## apply_boss_stats() içinde SATIR 564'teki GLOBAL_DEFENSE_BUFF/
	## multiplayer_defense_mult'tan ÖNCEKİ (daha küçük) max_health'ten
	## hesaplanmıştı - yani boss savunma amaçlı daha da güçlendirildikten
	## sonra bile ödülü hâlâ o buff'tan ÖNCEKİ, daha zayıf haliyle
	## sınırlıydı. Şimdi aynı oranlarla (bkz. enemy.gd apply_boss_stats)
	## NİHAİ (buff'lı) can üzerinden yeniden hesaplanıyor.
	## KÖK NEDEN DÜZELTMESİ (kullanıcı bildirimi: "Bossların altın düşürme
	## oranı hala çok bozuk, %92 azalt düşen expyi de %92 azalt") - buradaki
	## 0.34/0.09/0.14 SABİT KOPYALARI enemy.gd'deki apply_boss_stats() iki
	## kez güncellenirken (%50 sonra %92 azaltma) hiç güncellenmemişti - bu
	## fonksiyon apply_boss_stats()'tan SONRA çalışıp xp_value/gold_min/
	## gold_max'ı bu ESKİ/yüksek oranlarla ÜZERİNE YAZDIĞI için önceki
	## azaltmaların HİÇBİRİ oyunda gerçekten etkili olmuyordu (CLAUDE.md'nin
	## uyardığı "aynı bilgiye iki ayrı yerden referans" hata sınıfı). Artık
	## kopya YOK - enemy.gd'deki TEK kaynak sabitler doğrudan okunuyor.
	if enemy.is_boss:
		## bkz. DURABILITY_CUT_2026_09_25: ödül, 2026-09-25 can kesintisinden önceki can üzerinden (ödüller değişmesin).
		var reward_health: float = enemy.max_health / DURABILITY_CUT_2026_09_25 / BOSS_CUT_2026_09_25B / DURABILITY_CUT_2026_09_26
		reward_health /= boss_health_pacing(enemy_tier) ## BOSS_PACING can çarpanı ödülü düşürmesin (ödüller değişmez)
		reward_health /= late_cut ## Kademe 3+ can düşüşü de ödülü düşürmesin
		enemy.xp_value = round(reward_health * Enemy.BOSS_XP_HEALTH_RATIO)
		enemy.gold_min = max(1, int(reward_health * Enemy.BOSS_GOLD_MIN_HEALTH_RATIO))
		enemy.gold_max = max(enemy.gold_min + 1, int(reward_health * Enemy.BOSS_GOLD_MAX_HEALTH_RATIO))
		enemy.gold_chance = 1.0
