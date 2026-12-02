extends RefCounted
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

## RUH AĞACI (madde 888, kullanıcı isteği 2026-12-02): Ruh Mağazası "GELİŞTİRMELER" sekmesi artık dallı bir yetenek ağacı. Eski 20 düz
## geliştirmenin yerini aldı (prototip: docs/oneri/ruh_agaci_prototip.html, madde 881).
##
## PARA BİRİMİ: Ruh Kıymığı DEĞİL. Her koşu "Ustalık Puanı" (UP) verir (meta_progress.gd, kıymıkla AYNI rol-adil ölçüler: süre, kademe,
## sonsuz kat, zafer, başarım; kıymık başına MetaProgress.MASTERY_PER_SHARD UP). Biriken UP "Ustalık Seviyesi"ni yükseltir, her seviye
## POINTS_PER_LEVEL "Gelişim Puanı" (GP) verir; ağacın düğümleri GP ile alınır. Puanlar SAKLANMAZ: toplam = seviye x POINTS_PER_LEVEL,
## harcanan = sahip olunan düğüm kademelerinin bedeli -> sıfırlama BEDAVA (yalnız düğümler silinir, puan geri gelir).
##
## ADİL FİYAT (bedel tablosu NODES "costs"): eski kıymık fiyatlarının değer ORANI korundu. Statların toplam etkisi eski geliştirmeyle aynı
## (ör. Saldırı Gücü 15 x +2 -> 5 x +6), toplam bedeli de eski kıymık fiyatı / 75 (1 GP ~ 75 kıymıklık değer; en ucuz stat kademesi = 1 GP).
## Kademe bedeli dal içinde artar (ilk kademe ucuz). Özel düğümler derinliğe göre: özel etki 5, çatal 6, köprü özel etkisi 6, ana taş 10
## (eski kıymık tahminleri 400 / 500 / 500 / 1000 ile aynı oran); Ücretsiz/Evrim Karıştırma 4 (300 kıymık), Dirilme Hakkı 8 (600 kıymık).
## Çatal ve ana taş çiftlerinin bedeli EŞİT (biri alınınca diğeri kapanır). Ağacın tamamı (her çiftten biri) tree_total() = 276 GP = 92 seviye.
##
## SEVİYE EĞRİSİ: seviye L -> L+1 için XP_FIRST + XP_STEP * L UP. Ortalama bir koşu (~20 dk, kademe 6) ~85 kıymık = ~850 UP: ilk koşu
## seviye atlatır, ağacın tamamı ~95 ortalama koşu (eski listenin tamamı ~145 koşuydu, kıymıklar karakter/silah için de harcanıyordu).
##
## ÇOK OYUNCULU: her oyuncu KENDİ ağacını kendi oyuncusuna uygular (kilitlerle aynı güven modeli). Dirilme hakkı host'ta tutulduğu için
## başlangıçta host'a bildirilir (NetworkManager.announce_meta_revive_bonus; Ölümsüz İrade -1 dahil).
## Özel etkiler oyuncu tarafında (player.gd "RUH AĞACI" bölümü, enemy.gd take_damage içindeki hasar çarpanı); değerler TEK yerde: FX.

const MetaProgress: GDScript = preload("res://scripts/meta_progress.gd")

## Etki birimi: PCT = kesir (0.08 -> "%8"), FLAT = düz sayı, COUNT = adet.
const PCT := "pct"
const FLAT := "flat"
const COUNT := "count"

## ---------------------------------------------------------------- STATLAR
## Ağaçtaki stat düğümleri bunlara eklenir; oyuncu `bonus(id)` okur. Karaktere özel stat (characters.gd SIGNATURE, madde 677) da bu kimliklerle
## ad/ikon/biçim alır - kimlikler eski 20 geliştirmeyle AYNI kaldı (+ 3 yeni: dodge, range, exp_gain).
## Her satır: id, name, desc, icon (stat_icon.gd ICON_PATHS anahtarı), unit; isteğe bağlı "short" (dar yerde kısa ad).
const LIST: Array = [
	{"id": "pickup", "name": "Toplama Mesafesi", "desc": "Altın, XP ve eşyaları daha uzaktan toplarsın.", "icon": "pickup_range", "unit": PCT},
	{"id": "attack", "name": "Saldırı Gücü", "desc": "Tüm saldırı ve yetenek hasarın artar.", "icon": "damage", "unit": FLAT},
	{"id": "atk_speed", "name": "Saldırı Hızı", "desc": "Silahların daha sık vurur.", "icon": "fire_rate", "unit": PCT},
	{"id": "regen", "name": "Can Yenilenmesi", "desc": "5 saniyede yenilenen can artar.", "icon": "health_regen", "unit": FLAT},
	{"id": "health", "name": "Can", "desc": "Azami canın artar.", "icon": "max_health", "unit": FLAT},
	## "1" GameManager.LIFESTEAL_HEAL ile aynı olmalı (cila A5; doğru anlatım stats_panel.gd'de de var)
	{"id": "lifesteal", "name": "Can Çalma", "desc": "Her isabette bu ihtimalle 1 can yenilersin (alan hasarında etkisi %33).", "icon": "lifesteal", "unit": PCT},
	{"id": "speed", "name": "Hareket Hızı", "desc": "Daha hızlı koşarsın.", "icon": "speed", "unit": PCT},
	{"id": "shield_amount", "name": "Kalkan Miktarı", "desc": "Azami mana kalkanın artar.", "icon": "shield_amount", "unit": PCT},
	{"id": "shield_regen", "name": "Kalkan Yenilenmesi", "desc": "Mana kalkanın saniyede daha çok yenilenir.", "icon": "shield_regen", "unit": FLAT},
	{"id": "heal_power", "name": "İyileştirme ve Kalkan Gücü", "short": "Şifa Gücü", "desc": "Sağladığın tüm can ve kalkan büyür.", "icon": "heal_power", "unit": PCT},
	{"id": "crit_chance", "name": "Kritik Oran", "desc": "Kritik vuruş şansın artar.", "icon": "crit_chance", "unit": PCT},
	{"id": "crit_damage", "name": "Kritik Hasar", "desc": "Kritik vuruşların daha çok vurur.", "icon": "crit_damage", "unit": PCT},
	{"id": "luck", "name": "Şans", "desc": "Yaratıkların bir şey düşürme ihtimali artar.", "icon": "luck", "unit": FLAT},
	{"id": "discount", "name": "Fiyat İndirimi", "desc": "Dükkan fiyatları düşer (Para ruhaniyle toplanır, en fazla %50).", "icon": "discount", "unit": PCT},
	{"id": "shield_protection", "name": "Kalkan Soğurma", "desc": "Mana kalkanın hasarın daha büyük kısmını emer.", "icon": "shield_protection", "unit": PCT},
	{"id": "free_reroll", "name": "Ücretsiz Karıştırma", "desc": "Her level atlama kartında karıştırmanın ilki bedava.", "icon": "free_reroll", "unit": COUNT},
	{"id": "evo_reroll", "name": "Evrim Karıştırma", "short": "Evrim Yenile", "desc": "Oyun başına ücretsiz evrim kartı karıştırma hakkın 1'den 2'ye çıkar.", "icon": "evo_reroll", "unit": COUNT},
	{"id": "revive", "name": "Dirilme Hakkı", "desc": "Her koşuya +1 dirilme hakkıyla başlarsın.", "icon": "revive", "unit": COUNT},
	{"id": "cooldown", "name": "Bekleme Süresi Azaltma", "desc": "Yeteneklerin daha çabuk yenilenir (en fazla %60).", "icon": "cooldown_reduction", "unit": PCT},
	{"id": "skill_cost", "name": "Yetenek Mana K. Bedeli", "desc": "Yetenekler daha az mana kalkanı harcar.", "icon": "shield_amount", "unit": PCT},
	{"id": "shield_pen", "name": "Kalkan Delme", "desc": "Yaratıkların kalkan soğurmasını deler.", "icon": "shield_pen_percent", "unit": PCT},
	{"id": "dodge", "name": "Sıvışma", "desc": "Saldırılardan kaçınma şansın artar (en fazla %40).", "icon": "dodge", "unit": PCT},
	{"id": "range", "name": "Menzil", "desc": "Silahların daha uzağa vurur.", "icon": "range", "unit": PCT},
	{"id": "exp_gain", "name": "Tecrübe Kazanımı", "desc": "Kazandığın XP artar.", "icon": "exp_gain", "unit": PCT},
]

const DISCOUNT_CAP := 0.5
const BASE_REVIVES := 3
const BASE_FREE_EVO_REROLLS := 1 ## koşu başına ücretsiz EVRİM kartı karıştırması (Evrim Karıştırma düğümü +1 -> en fazla 2)

## ---------------------------------------------------------------- USTALIK / GELİŞİM PUANI
const XP_FIRST := 300 ## seviye 0 -> 1 için gereken Ustalık Puanı
const XP_STEP := 12 ## her seviyede gereksinime eklenen
const POINTS_PER_LEVEL := 3 ## her ustalık seviyesi bu kadar gelişim puanı verir

## ---------------------------------------------------------------- AĞAÇ
const K_ROOT := "root"
const K_STAT := "stat" ## kademeli stat
const K_NOTABLE := "notable" ## tek alımlık özel etki
const K_FORK := "fork" ## dal ortası çatal: çiftten biri
const K_KEY := "key" ## dal ucu ana taş: çiftten biri (artı + eksi)

## Dallar: ad + sütun (ağaç görünümü konumları ızgara biriminde; x 1..15, y 0 kök .. 6 ana taş).
const BRANCHES := {
	"talih": {"name": "TALİH", "x": 2},
	"can": {"name": "CAN", "x": 6},
	"kalkan": {"name": "KALKAN", "x": 10},
	"saldiri": {"name": "SALDIRI", "x": 14},
	"kopru": {"name": "KÖPRÜ"},
	"kok": {"name": "KÖK"},
}

## ÖZEL ETKİ DEĞERLERİ - tek yer: oyuncu kodu fx_value(fx, anahtar) ile okur, açıklama satırları (NODES "lines") da buradan biçimlenir.
const FX := {
	"ilk_kan": {}, ## canı tam yaratığa ilk vuruş her zaman kritik
	"agir_el": {"dmg": 0.18, "atk_speed": 0.08},
	"seri_el": {"atk_speed": 0.15, "dmg": 0.06},
	"cam_top": {"dmg": 0.30, "hp": 0.25},
	"kizginlik": {"time": 4.0, "atk_speed": 0.05, "stacks": 5.0, "base": 0.05},
	"kalkan_patlamasi": {"radius": 150.0, "push": 90.0, "stun": 1.0, "cd": 30.0},
	"sabirli_kalkan": {"delay": 3.0, "mult": 2.0},
	"savas_kalkani": {"shield": 2.0},
	"mana_zirhi": {"regen": 0.40},
	"kan_buyusu": {"hp_rate": 0.5},
	"ikinci_nefes": {"hp": 0.30, "heal": 0.20, "time": 4.0, "cd": 45.0},
	"kalin_deri": {"flat": 2.0},
	"kana_susamis": {"mult": 2.0},
	"olumsuz_irade": {"invuln": 2.0, "revive": 1.0},
	"dev": {"hp": 0.35, "speed": 0.08},
	"tasan_sifa": {},
	"ruh_kilici": {"shield": 0.5, "dmg": 0.12},
	"hazine_avcisi": {"gold": 0.25},
	"bilge": {"exp": 0.20},
	"kumarbaz": {"rerolls": 2.0, "luck": 5.0, "cost": 2.0},
	"ruh_hasadi": {"gain": 0.30, "dmg": 0.10},
}

## Düğümler. Ortak: id, kind, branch, x, y, costs (kademe başına GP; uzunluğu = azami kademe). Stat düğümü: stat + per (kademe başı etki;
## ad/açıklama/ikon LIST'ten, "name" verilirse o). Özel düğüm: icon, name, desc, fx, lines ([tür, kalıp, [[FX anahtarı, birim], ...]];
## tür "up" yeşil / "down" kırmızı / "note" soluk), ex (birlikte alınamayan eşi). Dirilme/Karıştırma gibi tek alımlık statlar: stat + per + kind notable.
const NODES: Array = [
	{"id": "root", "kind": K_ROOT, "branch": "kok", "x": 8.0, "y": 0.0, "icon": "soul", "name": "Ruh Çekirdeği", "costs": [],
		"desc": "Ağacın kökü, her zaman açık. Buradan dört dala uzanırsın; dalların arasındaki köprüler karma yapılara izin verir."},
	## TALİH
	{"id": "t1", "kind": K_STAT, "branch": "talih", "x": 2.0, "y": 1.0, "stat": "pickup", "per": 0.16, "costs": [1, 1, 1, 1, 1]},
	{"id": "t2a", "kind": K_STAT, "branch": "talih", "x": 1.0, "y": 2.0, "stat": "luck", "per": 1.0, "costs": [1, 2, 2, 2, 2]},
	{"id": "t2b", "kind": K_STAT, "branch": "talih", "x": 2.0, "y": 2.0, "stat": "discount", "per": 0.02, "costs": [1, 1, 1, 2, 2]},
	{"id": "t2c", "kind": K_STAT, "branch": "talih", "x": 3.0, "y": 2.0, "stat": "exp_gain", "per": 0.04, "costs": [1, 1, 2, 2]},
	{"id": "t3", "kind": K_NOTABLE, "branch": "talih", "x": 2.0, "y": 3.0, "stat": "free_reroll", "per": 1.0, "costs": [4]},
	{"id": "t4a", "kind": K_FORK, "branch": "talih", "x": 1.0, "y": 4.0, "icon": "discount", "name": "Hazine Avcısı", "fx": "hazine_avcisi", "ex": "t4b", "costs": [6],
		"desc": "Altın odaklı koşu.", "lines": [["up", "Kazandığın altın +%s", [["gold", PCT]]]]},
	{"id": "t4b", "kind": K_FORK, "branch": "talih", "x": 3.0, "y": 4.0, "icon": "exp_gain", "name": "Bilge", "fx": "bilge", "ex": "t4a", "costs": [6],
		"desc": "Daha erken level atlarsın.", "lines": [["up", "Kazandığın tecrübe +%s", [["exp", PCT]]]]},
	{"id": "t5", "kind": K_NOTABLE, "branch": "talih", "x": 2.0, "y": 5.0, "stat": "evo_reroll", "per": 1.0, "costs": [4]},
	{"id": "t6a", "kind": K_KEY, "branch": "talih", "x": 1.0, "y": 6.0, "icon": "luck", "name": "Kumarbaz", "fx": "kumarbaz", "ex": "t6b", "costs": [10],
		"desc": "Zarı sık atarsın, ama ücretlisi pahalıdır.", "lines": [["up", "Her level kartında +%s ücretsiz karıştırma", [["rerolls", COUNT]]],
			["up", "Şans +%s", [["luck", FLAT]]], ["down", "Ücretli karıştırma %s katı pahalı", [["cost", FLAT]]]]},
	{"id": "t6b", "kind": K_KEY, "branch": "talih", "x": 3.0, "y": 6.0, "icon": "soul", "name": "Ruh Hasadı", "fx": "ruh_hasadi", "ex": "t6a", "costs": [10],
		"desc": "Koşulardan daha zengin dönersin, ama elin hafifler.", "lines": [["up", "Koşudan kazanılan Ruh Kıymığı ve Ustalık Puanı +%s", [["gain", PCT]]],
			["down", "Verdiğin hasar -%s", [["dmg", PCT]]]]},
	## köprü TALİH - CAN
	{"id": "b1s", "kind": K_STAT, "branch": "kopru", "x": 4.0, "y": 2.5, "stat": "speed", "per": 0.03, "costs": [1, 2, 2, 2]},
	{"id": "b1n", "kind": K_NOTABLE, "branch": "kopru", "x": 4.0, "y": 3.5, "stat": "revive", "per": 1.0, "costs": [8]},
	## CAN
	{"id": "c1", "kind": K_STAT, "branch": "can", "x": 6.0, "y": 1.0, "stat": "health", "per": 12.0, "costs": [1, 1, 1, 1, 2]},
	{"id": "c2a", "kind": K_STAT, "branch": "can", "x": 5.0, "y": 2.0, "stat": "regen", "per": 3.0, "costs": [1, 2, 2, 2]},
	{"id": "c2b", "kind": K_STAT, "branch": "can", "x": 6.0, "y": 2.0, "stat": "lifesteal", "per": 0.03, "costs": [2, 2, 2, 2, 2]},
	{"id": "c2c", "kind": K_STAT, "branch": "can", "x": 7.0, "y": 2.0, "stat": "dodge", "per": 0.015, "costs": [1, 2, 2, 2]},
	{"id": "c3", "kind": K_NOTABLE, "branch": "can", "x": 6.0, "y": 3.0, "icon": "health_regen", "name": "İkinci Nefes", "fx": "ikinci_nefes", "costs": [5],
		"desc": "Zor anda toparlanırsın.", "lines": [["up", "Canın %s altına inince %s sn içinde azami canının %s kadarı yenilenir", [["hp", PCT], ["time", FLAT], ["heal", PCT]]],
			["note", "%s sn'de bir tetiklenir", [["cd", FLAT]]]]},
	{"id": "c4a", "kind": K_FORK, "branch": "can", "x": 5.0, "y": 4.0, "icon": "max_health", "name": "Kalın Deri", "fx": "kalin_deri", "ex": "c4b", "costs": [6],
		"desc": "Küçük vuruşları hissetmezsin.", "lines": [["up", "Canına gelen her vuruş %s eksik (en az 1)", [["flat", FLAT]]]]},
	{"id": "c4b", "kind": K_FORK, "branch": "can", "x": 7.0, "y": 4.0, "icon": "lifesteal", "name": "Kana Susamış", "fx": "kana_susamis", "ex": "c4a", "costs": [6],
		"desc": "Vurdukça yaşarsın.", "lines": [["up", "Can çalmayla gelen can %s katı", [["mult", FLAT]]]]},
	{"id": "c5", "kind": K_STAT, "branch": "can", "x": 6.0, "y": 5.0, "stat": "health", "per": 15.0, "costs": [1, 2, 2], "name": "Güçlü Beden"},
	{"id": "c6a", "kind": K_KEY, "branch": "can", "x": 5.0, "y": 6.0, "icon": "revive", "name": "Ölümsüz İrade", "fx": "olumsuz_irade", "ex": "c6b", "costs": [10],
		"desc": "Ölümü bir kez geri çevirirsin.", "lines": [["up", "Koşu başına 1 kez: ölümcül vuruşta 1 canla kalır, %s sn dokunulmaz olursun", [["invuln", FLAT]]],
			["down", "Dirilme hakkı -%s", [["revive", COUNT]]]]},
	{"id": "c6b", "kind": K_KEY, "branch": "can", "x": 7.0, "y": 6.0, "icon": "heal_power", "name": "Dev", "fx": "dev", "ex": "c6a", "costs": [10],
		"desc": "Kocaman bir can havuzu, ağır adımlar.", "lines": [["up", "Koşu başında azami can +%s", [["hp", PCT]]], ["down", "Hareket hızı -%s", [["speed", PCT]]]]},
	## köprü CAN - KALKAN
	{"id": "b2s", "kind": K_STAT, "branch": "kopru", "x": 8.0, "y": 2.5, "stat": "heal_power", "per": 0.05, "costs": [2, 2, 2, 2]},
	{"id": "b2n", "kind": K_NOTABLE, "branch": "kopru", "x": 8.0, "y": 3.5, "icon": "shield_regen", "name": "Taşan Şifa", "fx": "tasan_sifa", "costs": [6],
		"desc": "Fazla iyileşme boşa gitmez.", "lines": [["up", "Canın doluyken gelen iyileşme kalkanına eklenir", []]]},
	## KALKAN
	{"id": "k1", "kind": K_STAT, "branch": "kalkan", "x": 10.0, "y": 1.0, "stat": "shield_amount", "per": 0.08, "costs": [1, 1, 2, 2]},
	{"id": "k2a", "kind": K_STAT, "branch": "kalkan", "x": 9.0, "y": 2.0, "stat": "shield_regen", "per": 0.8, "costs": [1, 1, 1, 2, 2]},
	{"id": "k2b", "kind": K_STAT, "branch": "kalkan", "x": 10.0, "y": 2.0, "stat": "cooldown", "per": 0.03, "costs": [2, 2, 2, 2]},
	{"id": "k2c", "kind": K_STAT, "branch": "kalkan", "x": 11.0, "y": 2.0, "stat": "skill_cost", "per": 0.05, "costs": [1, 2, 2, 2]},
	{"id": "k3", "kind": K_NOTABLE, "branch": "kalkan", "x": 10.0, "y": 3.0, "icon": "shield_pen_percent", "name": "Kalkan Patlaması", "fx": "kalkan_patlamasi", "costs": [5],
		"desc": "Kalkanın kırılınca çevrene vurursun.", "lines": [["up", "Kalkan tükenince yakındaki yaratıklar geri itilir ve %s sn sersemler", [["stun", FLAT]]],
			["note", "%s sn'de bir tetiklenir", [["cd", FLAT]]]]},
	{"id": "k4a", "kind": K_FORK, "branch": "kalkan", "x": 9.0, "y": 4.0, "icon": "shield_regen", "name": "Sabırlı Kalkan", "fx": "sabirli_kalkan", "ex": "k4b", "costs": [6],
		"desc": "Geri çekil, toparlan.", "lines": [["up", "%s sn hasar almazsan kalkan yenilenmesi %s katı", [["delay", FLAT], ["mult", FLAT]]]]},
	{"id": "k4b", "kind": K_FORK, "branch": "kalkan", "x": 11.0, "y": 4.0, "icon": "shield_amount", "name": "Savaş Kalkanı", "fx": "savas_kalkani", "ex": "k4a", "costs": [6],
		"desc": "Öldürdükçe kalkanın dolar.", "lines": [["up", "Her öldürme kalkanına +%s", [["shield", FLAT]]]]},
	{"id": "k5", "kind": K_STAT, "branch": "kalkan", "x": 10.0, "y": 5.0, "stat": "shield_protection", "per": 0.02, "costs": [1, 1, 2, 2, 2]},
	{"id": "k6a", "kind": K_KEY, "branch": "kalkan", "x": 9.0, "y": 6.0, "icon": "shield_protection", "name": "Mana Zırhı", "fx": "mana_zirhi", "ex": "k6b", "costs": [10],
		"desc": "Kalkan varken canına dokunulmaz.", "lines": [["up", "Kalkanın hasarın tamamını emer", []], ["down", "Kalkan yenilenmesi -%s", [["regen", PCT]]]]},
	{"id": "k6b", "kind": K_KEY, "branch": "kalkan", "x": 11.0, "y": 6.0, "icon": "cooldown_reduction", "name": "Kan Büyüsü", "fx": "kan_buyusu", "ex": "k6a", "costs": [10],
		"desc": "Yeteneklerini canınla beslersin.", "lines": [["up", "Yetenekler kalkan harcamaz", []],
			["down", "Bedelin %s kadarını candan ödersin (seni 1 canın altına indirmez)", [["hp_rate", PCT]]]]},
	## köprü KALKAN - SALDIRI
	{"id": "b3s", "kind": K_STAT, "branch": "kopru", "x": 12.0, "y": 2.5, "stat": "range", "per": 0.04, "costs": [1, 1, 2, 2]},
	{"id": "b3n", "kind": K_NOTABLE, "branch": "kopru", "x": 12.0, "y": 3.5, "icon": "crit_chance", "name": "Ruh Kılıcı", "fx": "ruh_kilici", "costs": [6],
		"desc": "Dolu kalkan, keskin kılıç.", "lines": [["up", "Kalkanın %s üstündeyken verdiğin hasar +%s", [["shield", PCT], ["dmg", PCT]]]]},
	## SALDIRI
	{"id": "s1", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 1.0, "stat": "attack", "per": 6.0, "costs": [2, 2, 3, 3, 4]},
	{"id": "s2a", "kind": K_STAT, "branch": "saldiri", "x": 13.0, "y": 2.0, "stat": "atk_speed", "per": 0.04, "costs": [1, 2, 2, 2, 2]},
	{"id": "s2b", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 2.0, "stat": "crit_chance", "per": 0.02, "costs": [1, 2, 2, 2, 2]},
	{"id": "s2c", "kind": K_STAT, "branch": "saldiri", "x": 15.0, "y": 2.0, "stat": "crit_damage", "per": 0.06, "costs": [1, 2, 2, 2, 2]},
	{"id": "s3", "kind": K_NOTABLE, "branch": "saldiri", "x": 14.0, "y": 3.0, "icon": "crit_damage", "name": "İlk Kan", "fx": "ilk_kan", "costs": [5],
		"desc": "Her savaşa sert girersin.", "lines": [["up", "Canı tam yaratığa vuruşun her zaman kritik", []]]},
	{"id": "s4a", "kind": K_FORK, "branch": "saldiri", "x": 13.0, "y": 4.0, "icon": "knockback", "name": "Ağır El", "fx": "agir_el", "ex": "s4b", "costs": [6],
		"desc": "Az ama sert vur.", "lines": [["up", "Verdiğin hasar +%s", [["dmg", PCT]]], ["down", "Saldırı hızı -%s", [["atk_speed", PCT]]]]},
	{"id": "s4b", "kind": K_FORK, "branch": "saldiri", "x": 15.0, "y": 4.0, "icon": "fire_rate", "name": "Seri El", "fx": "seri_el", "ex": "s4a", "costs": [6],
		"desc": "Çok ve hızlı vur.", "lines": [["up", "Saldırı hızı +%s", [["atk_speed", PCT]]], ["down", "Verdiğin hasar -%s", [["dmg", PCT]]]]},
	{"id": "s5", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 5.0, "stat": "shield_pen", "per": 0.02, "costs": [1, 2, 2, 2, 2]},
	{"id": "s6a", "kind": K_KEY, "branch": "saldiri", "x": 13.0, "y": 6.0, "icon": "damage", "name": "Cam Top", "fx": "cam_top", "ex": "s6b", "costs": [10],
		"desc": "Çok vurursun, çabuk düşersin.", "lines": [["up", "Verdiğin hasar +%s", [["dmg", PCT]]], ["down", "Koşu başında azami can -%s", [["hp", PCT]]]]},
	{"id": "s6b", "kind": K_KEY, "branch": "saldiri", "x": 15.0, "y": 6.0, "icon": "evo_reroll", "name": "Kızgınlık", "fx": "kizginlik", "ex": "s6a", "costs": [10],
		"desc": "Öldürdükçe hızlanırsın.", "lines": [["up", "Her öldürme %s sn boyunca saldırı hızı +%s, %s kez birikir", [["time", FLAT], ["atk_speed", PCT], ["stacks", COUNT]]],
			["down", "Birikim yokken saldırı hızı -%s", [["base", PCT]]]]},
]

## Bağlantılar: her dal kök -> giriş -> 3 stat -> özel etki -> çatal çifti -> derin stat -> ana taş çifti; köprüler komşu dalların dış statlarına bağlı.
const BRIDGE_LINKS := [["t2c", "b1s"], ["b1s", "c2a"], ["b1s", "b1n"], ["c2c", "b2s"], ["b2s", "k2a"], ["b2s", "b2n"],
	["k2c", "b3s"], ["b3s", "s2a"], ["b3s", "b3n"]]

static var _by_id: Dictionary = {}
static var _links: Array = []
static var _adj: Dictionary = {}


## ---------------------------------------------------------------- tablo
static func _index() -> void:
	if not _by_id.is_empty():
		return
	for n: Dictionary in NODES:
		_by_id[n["id"]] = n
		_adj[n["id"]] = []
	for p: String in ["t", "c", "k", "s"]:
		_links.append(["root", p + "1"])
		for s: String in ["2a", "2b", "2c"]:
			_links.append([p + "1", p + s])
			_links.append([p + s, p + "3"])
		_links.append_array([[p + "3", p + "4a"], [p + "3", p + "4b"], [p + "4a", p + "5"], [p + "4b", p + "5"], [p + "5", p + "6a"], [p + "5", p + "6b"]])
	_links.append_array(BRIDGE_LINKS)
	for l: Array in _links:
		(_adj[l[0]] as Array).append(l[1])
		(_adj[l[1]] as Array).append(l[0])


## Stat kimlikleri (eski API).
static func ids() -> Array:
	var out: Array = []
	for d: Dictionary in LIST:
		out.append(d["id"])
	return out


## Stat tanımı (ad / kısa ad / açıklama / ikon / birim).
static func def(id: String) -> Dictionary:
	for d: Dictionary in LIST:
		if d["id"] == id:
			return d
	return {}


static func node_ids() -> Array:
	var out: Array = []
	for n: Dictionary in NODES:
		out.append(n["id"])
	return out


## Düğüm tanımı; stat düğümünde ad/açıklama/ikon stat tanımından doldurulur ("name" verilmişse o kalır).
static func node(id: String) -> Dictionary:
	_index()
	var n: Dictionary = _by_id.get(id, {})
	if n.is_empty() or not n.has("stat"):
		return n
	var d: Dictionary = def(str(n["stat"]))
	var out: Dictionary = n.duplicate()
	if not out.has("name"):
		out["name"] = d.get("name", "")
	if not out.has("desc"):
		out["desc"] = d.get("desc", "")
	if not out.has("icon"):
		out["icon"] = d.get("icon", "")
	return out


static func links() -> Array:
	_index()
	return _links


static func neighbors(id: String) -> Array:
	_index()
	return _adj.get(id, [])


## Gelişmelerin oyuncuya uygulanıp uygulanmayacağı: başsız (headless) test koşuları geliştiricinin gerçek kaydını okumasın
## (stat testleri sayısal beklenti yazar); testler path_override ya da ortam yolu verirse AÇIK.
static func active() -> bool:
	if MetaProgress.path_override != "" or MetaProgress.GuardScript.dev_env(MetaProgress.ENV_PATH) != "":
		return true
	return DisplayServer.get_name() != "headless"


## ---------------------------------------------------------------- kademe / etki
static func _ranks() -> Dictionary:
	return MetaProgress.load_all()["tree"]


## Tablodaki ham düğüm (kopyasız; stat adı doldurulmaz - sık çağrılan hesaplar için).
static func _raw(id: String) -> Dictionary:
	_index()
	return _by_id.get(id, {})


static func rank(id: String) -> int:
	if id == "root":
		return 1
	var n: Dictionary = _raw(id)
	if n.is_empty():
		return 0
	return clampi(int(_ranks().get(id, 0)), 0, (n["costs"] as Array).size())


static func max_rank(id: String) -> int:
	if id == "root":
		return 1
	return (_raw(id).get("costs", []) as Array).size()


## Eski ad (dışarıdan çağıranlar için): düğümün azami kademesi.
static func max_level(id: String) -> int:
	return max_rank(id)


static func owned(id: String) -> bool:
	return rank(id) > 0


## Bir statın ağaçtan gelen toplam etkisi (kademe x kademe başı). Oyuncu/dükkan bunu okur; active() değilse 0.
static func bonus(stat: String) -> float:
	if not active():
		return 0.0
	var sum: float = 0.0
	for n: Dictionary in NODES:
		if str(n.get("stat", "")) == stat:
			sum += float(rank(str(n["id"]))) * float(n["per"])
	return sum


## Bir statın ağaçtan alınabilecek en yüksek toplamı (host'un dirilme tavanı vb.).
static func max_bonus(stat: String) -> float:
	var sum: float = 0.0
	for n: Dictionary in NODES:
		if str(n.get("stat", "")) == stat:
			sum += float((n["costs"] as Array).size()) * float(n["per"])
	return sum


## Özel etki alınmış mı (active() değilse hep false).
static func has_fx(fx: String) -> bool:
	if not active():
		return false
	for n: Dictionary in NODES:
		if str(n.get("fx", "")) == fx:
			return owned(str(n["id"]))
	return false


static func fx_value(fx: String, key: String) -> float:
	return float((FX.get(fx, {}) as Dictionary).get(key, 0.0))


## Alınmışsa değer, yoksa 0 (çarpan hesaplarında kısa yol).
static func fx_if(fx: String, key: String) -> float:
	return fx_value(fx, key) if has_fx(fx) else 0.0


## Ruh Hasadı: koşudan gelen kıymık + ustalık çarpanı (meta_progress.gd _grant / bank_run).
static func harvest_mult() -> float:
	return 1.0 + fx_if("ruh_hasadi", "gain")


## ---------------------------------------------------------------- bedel / puan
static func next_cost(id: String) -> int:
	var r: int = rank(id)
	var costs: Array = _raw(id).get("costs", [])
	return int(costs[r]) if r < costs.size() else 0


static func total_cost(id: String) -> int:
	var sum: int = 0
	for c in _raw(id).get("costs", []):
		sum += int(c)
	return sum


## Ağacın tamamı: her çatal / ana taş çiftinden yalnız biri sayılır.
static func tree_total() -> int:
	var sum: int = 0
	for n: Dictionary in NODES:
		var ex: String = str(n.get("ex", ""))
		if ex != "" and ex < str(n["id"]):
			continue
		sum += total_cost(str(n["id"]))
	return sum


static func points_spent() -> int:
	var sum: int = 0
	var ranks: Dictionary = _ranks()
	for id: String in ranks.keys():
		var costs: Array = _raw(id).get("costs", [])
		for i in range(mini(int(ranks[id]), costs.size())):
			sum += int(costs[i])
	return sum


static func mastery_xp() -> int:
	return MetaProgress.mastery_xp()


## Seviye L'den L+1'e gereken UP.
static func xp_to_next(level: int) -> int:
	return XP_FIRST + XP_STEP * maxi(0, level)


## Seviye L'ye ulaşmak için toplam UP.
static func xp_for_level(level: int) -> int:
	var l: int = maxi(0, level)
	return XP_FIRST * l + XP_STEP * l * (l - 1) / 2


## Ağacın tamamını alacak kadar puan veren seviye: sonrası "AZAMİ" (UP birikir ama puan gelmez).
static func level_cap() -> int:
	return int(ceil(float(tree_total()) / float(POINTS_PER_LEVEL)))


static func level_for_xp(xp: int) -> int:
	var cap: int = level_cap()
	var l: int = 0
	while l < cap and xp >= xp_for_level(l + 1):
		l += 1
	return l


static func mastery_level() -> int:
	return level_for_xp(mastery_xp())


## [seviye, bu seviyede biriken UP, sonraki seviyeye gereken UP] (azamide gereken 0).
static func level_progress() -> Array:
	var xp: int = mastery_xp()
	var l: int = level_for_xp(xp)
	if l >= level_cap():
		return [l, 0, 0]
	return [l, xp - xp_for_level(l), xp_to_next(l)]


static func points_total() -> int:
	return mastery_level() * POINTS_PER_LEVEL


static func points_free() -> int:
	return maxi(0, points_total() - points_spent())


## ---------------------------------------------------------------- alım kuralları
## Çiftin eşi alınmışsa kapalı.
static func excluded(id: String) -> bool:
	var ex: String = str(_raw(id).get("ex", ""))
	return ex != "" and owned(ex)


## Bağlı bir düğüme sahip mi (kök hep sahip).
static func reachable(id: String) -> bool:
	if owned(id):
		return true
	for nb: String in neighbors(id):
		if owned(nb):
			return true
	return false


## Durum: "root" / "max" / "excl" / "lock" (bağlı değil) / "poor" (puan yetmiyor) / "can".
static func state(id: String) -> String:
	if id == "root":
		return "root"
	if rank(id) >= max_rank(id):
		return "max"
	if excluded(id):
		return "excl"
	if not reachable(id):
		return "lock"
	return "can" if points_free() >= next_cost(id) else "poor"


static func can_buy(id: String) -> bool:
	return state(id) == "can"


static func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var data: Dictionary = MetaProgress.load_all()
	(data["tree"] as Dictionary)[id] = rank(id) + 1
	MetaProgress.commit(data)
	return true


static func owned_ranks() -> int:
	var sum: int = 0
	for id: String in node_ids():
		if id != "root":
			sum += rank(id)
	return sum


static func can_reset() -> bool:
	return owned_ranks() > 0


## Bütün düğümleri siler (BEDAVA - puanlar seviyeden hesaplanır). Geri gelen puanı döner (-1: sıfırlanacak bir şey yok).
static func reset_all() -> int:
	if not can_reset():
		return -1
	var back: int = points_spent()
	var data: Dictionary = MetaProgress.load_all()
	data["tree"] = {}
	MetaProgress.commit(data)
	return back


## Şimdi alınabilecek düğüm sayısı (mağaza sol sütunu).
static func buyable_count() -> int:
	var n: int = 0
	for id: String in node_ids():
		if can_buy(id):
			n += 1
	return n


## ---------------------------------------------------------------- metin
## Mağaza metni: "+%24" / "+10" / "+1".
static func format_value(id: String, v: float) -> String:
	var d: Dictionary = def(id)
	match str(d.get("unit", FLAT)):
		PCT:
			return "+%%%s" % _trim(v * 100.0)
		COUNT:
			return "+%d" % int(round(v))
	return "+%s" % _trim(v)


## Bir FX değerini birimiyle: PCT "%30", FLAT "2", COUNT "1" (işaret kalıpta).
static func _fx_text(fx: String, key: String, unit: String) -> String:
	var v: float = fx_value(fx, key)
	if unit == PCT:
		return "%%%s" % _trim(v * 100.0)
	if unit == COUNT:
		return str(int(round(v)))
	return _trim(v)


## Özel düğümün etki satırları seçili dilde: [[tür, metin], ...] (tür "up" / "down" / "note").
static func line_texts(id: String) -> Array:
	var n: Dictionary = node(id)
	var out: Array = []
	var fx: String = str(n.get("fx", ""))
	for l: Array in n.get("lines", []):
		var args: Array = []
		for k: Array in l[2]:
			args.append(_fx_text(fx, str(k[0]), str(k[1])))
		var tpl: String = Loc.t(str(l[1]))
		out.append([str(l[0]), Loc.pct(tpl % args if not args.is_empty() else tpl)])
	return out


static func _trim(v: float) -> String:
	var s: String = "%.2f" % v
	while s.contains(".") and (s.ends_with("0") or s.ends_with(".")):
		s = s.substr(0, s.length() - 1)
	return s
