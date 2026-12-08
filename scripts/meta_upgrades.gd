extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const MetaProgress: GDScript = preload("res://scripts/meta_progress.gd")

const PCT := "pct"
const FLAT := "flat"
const COUNT := "count"

const LIST: Array = [
	{"id": "pickup", "name": "Toplama Mesafesi", "desc": "Altın, XP ve eşyaları daha uzaktan toplarsın.", "icon": "pickup_range", "unit": PCT},
	{"id": "attack", "name": "Saldırı Gücü", "desc": "Tüm saldırı ve yetenek hasarın artar.", "icon": "damage", "unit": FLAT},
	{"id": "atk_speed", "name": "Saldırı Hızı", "desc": "Silahların daha sık vurur.", "icon": "fire_rate", "unit": PCT},
	{"id": "regen", "name": "Can Yenilenmesi", "desc": "5 saniyede yenilenen can artar.", "icon": "health_regen", "unit": FLAT},
	{"id": "health", "name": "Can", "desc": "Azami canın artar.", "icon": "max_health", "unit": FLAT},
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
const BASE_FREE_EVO_REROLLS := 1

const XP_FIRST := 450
const XP_STEP := 55
const POINTS_PER_LEVEL := 2
const MAX_LEVEL := 40
const ROW_GATE := {2: 3, 3: 10, 4: 16, 5: 24, 6: 35}
static var extra_points: int = 0

const K_ROOT := "root"
const K_STAT := "stat"
const K_NOTABLE := "notable"
const K_FORK := "fork"
const K_KEY := "key"

const BRANCHES := {
	"talih": {"name": "TALİH", "x": 2},
	"can": {"name": "CAN", "x": 6},
	"kalkan": {"name": "KALKAN", "x": 10},
	"saldiri": {"name": "SALDIRI", "x": 14},
	"kopru": {"name": "KÖPRÜ"},
	"kok": {"name": "KÖK"},
}

const FX := {
	"kan_birikimi": {"kills": 40.0, "ap": 1.0, "max": 15.0},
	"agir_el": {"dmg": 0.18, "atk_speed": 0.1},
	"seri_el": {"atk_speed": 0.15, "dmg": 0.06},
	"cam_top": {"dmg": 0.25, "hp": 0.2},
	"kizginlik": {"time": 4.0, "atk_speed": 0.05, "stacks": 10.0, "base": 0.1},
	"kalkan_patlamasi": {"radius": 150.0, "push": 90.0, "stun": 1.0, "cd": 45.0},
	"sabirli_kalkan": {"delay": 6.0, "mult": 2.0},
	"savas_kalkani": {"shield": 2.0},
	"mana_zirhi": {"regen": 0.2},
	"kan_buyusu": {"hp_rate": 0.5},
	"ikinci_nefes": {"hp": 0.5, "heal": 0.06, "time": 10.0, "cd": 20.0},
	"kalin_deri": {"flat": 2.0},
	"kana_susamis": {"mult": 1.5},
	"olumsuz_irade": {"invuln": 2.0, "revive": 1.0},
	"dev": {"hp": 0.03, "speed": 0.006},
	"tasan_sifa": {},
	"ruh_kilici": {"shield": 0.5, "dmg": 0.1},
	"hazine_avcisi": {"gold": 0.2},
	"bilge": {"exp": 0.20},
	"kumarbaz": {"rerolls": 2.0, "luck": 6.0, "cost": 2.0},
	"ruh_hasadi": {"gain": 0.30, "dmg": 0.10},
}

const NODES: Array = [
	{"id": "root", "kind": K_ROOT, "branch": "kok", "x": 8.0, "y": 0.0, "icon": "soul", "name": "Ruh Çekirdeği", "costs": [],
		"desc": "Ağacın kökü, her zaman açık. Buradan dört dala uzanırsın; dalların arasındaki köprüler karma yapılara izin verir."},
	{"id": "t1", "kind": K_STAT, "branch": "talih", "x": 2.0, "y": 1.0, "stat": "pickup", "per": 0.16, "costs": [1, 1, 1, 1, 1]},
	{"id": "t2a", "kind": K_STAT, "branch": "talih", "x": 1.0, "y": 2.0, "stat": "luck", "per": 2.0, "costs": [1, 1, 2, 2, 2]},
	{"id": "t2b", "kind": K_STAT, "branch": "talih", "x": 2.0, "y": 2.0, "stat": "discount", "per": 0.02, "costs": [1, 1, 2]},
	{"id": "t2c", "kind": K_STAT, "branch": "talih", "x": 3.0, "y": 2.0, "stat": "exp_gain", "per": 0.04, "costs": [1, 1, 2, 2, 2]},
	{"id": "t3", "kind": K_NOTABLE, "branch": "talih", "x": 2.0, "y": 3.0, "stat": "free_reroll", "per": 1.0, "costs": [4]},
	{"id": "t4a", "kind": K_FORK, "branch": "talih", "x": 1.0, "y": 4.0, "icon": "discount", "name": "Hazine Avcısı", "fx": "hazine_avcisi", "ex": "t4b", "costs": [6],
		"desc": "Altın odaklı koşu.", "lines": [["up", "Kazandığın altın +%s", [["gold", PCT]]]]},
	{"id": "t4b", "kind": K_FORK, "branch": "talih", "x": 3.0, "y": 4.0, "icon": "exp_gain", "name": "Bilge", "fx": "bilge", "ex": "t4a", "costs": [6],
		"desc": "Daha erken level atlarsın.", "lines": [["up", "Bunun yerine başka bir özellik öner çünkü zaten exp kazanımı veren stat var. ", [["exp", PCT]]]]},
	{"id": "t5", "kind": K_NOTABLE, "branch": "talih", "x": 2.0, "y": 5.0, "stat": "evo_reroll", "per": 1.0, "costs": [4]},
	{"id": "t6a", "kind": K_KEY, "branch": "talih", "x": 1.0, "y": 6.0, "icon": "luck", "name": "Kumarbaz", "fx": "kumarbaz", "ex": "t6b", "costs": [10],
		"desc": "Zarı sık atarsın, ama ücretlisi pahalıdır.", "lines": [["up", "Her level kartında +%s ücretsiz karıştırma", [["rerolls", COUNT]]],
			["up", "Şans +%s", [["luck", FLAT]]], ["down", "Ücretli karıştırma %s katı pahalı", [["cost", FLAT]]]]},
	{"id": "t6b", "kind": K_KEY, "branch": "talih", "x": 3.0, "y": 6.0, "icon": "soul", "name": "Ruh Hasadı", "fx": "ruh_hasadi", "ex": "t6a", "costs": [10],
		"desc": "Koşulardan daha zengin dönersin, ama elin hafifler.", "lines": [["up", "Koşudan kazanılan Ruh Kıymığı ve Ustalık Puanı +%s", [["gain", PCT]]],
			["down", "Verdiğin hasar -%s", [["dmg", PCT]]]]},
	{"id": "b1s", "kind": K_STAT, "branch": "kopru", "x": 4.0, "y": 2.5, "stat": "speed", "per": 0.02, "costs": [1, 1, 2]},
	{"id": "b1n", "kind": K_NOTABLE, "branch": "kopru", "x": 4.0, "y": 3.5, "stat": "revive", "per": 1.0, "costs": [6]},
	{"id": "c1", "kind": K_STAT, "branch": "can", "x": 6.0, "y": 1.0, "stat": "health", "per": 8.0, "costs": [1, 1, 1, 2, 2, 2]},
	{"id": "c2a", "kind": K_STAT, "branch": "can", "x": 5.0, "y": 2.0, "stat": "regen", "per": 3.0, "costs": [1, 1, 1, 2, 2]},
	{"id": "c2b", "kind": K_STAT, "branch": "can", "x": 6.0, "y": 2.0, "stat": "lifesteal", "per": 0.02, "costs": [1, 1, 1, 2, 2]},
	{"id": "c2c", "kind": K_STAT, "branch": "can", "x": 7.0, "y": 2.0, "stat": "dodge", "per": 0.015, "costs": [1, 1, 2, 2]},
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
	{"id": "c6b", "kind": K_KEY, "branch": "can", "x": 7.0, "y": 6.0, "icon": "heal_power", "name": "Dev", "fx": "dev", "ex": "c6a", "costs": [10], "fx_per_rank": true,
		"desc": "Kocaman bir can havuzu, ağır adımlar.", "lines": [["up", "Koşu başında azami can +%s", [["hp", PCT]]], ["down", "Hareket hızı -%s", [["speed", PCT]]]]},
	{"id": "b2s", "kind": K_STAT, "branch": "kopru", "x": 8.0, "y": 2.5, "stat": "heal_power", "per": 0.05, "costs": [2, 2, 2]},
	{"id": "b2n", "kind": K_NOTABLE, "branch": "kopru", "x": 8.0, "y": 3.5, "icon": "shield_regen", "name": "Taşan Şifa", "fx": "tasan_sifa", "costs": [6],
		"desc": "Fazla iyileşme boşa gitmez.", "lines": [["up", "Canın doluyken gelen iyileşme kalkanına eklenir", []]]},
	{"id": "k1", "kind": K_STAT, "branch": "kalkan", "x": 10.0, "y": 1.0, "stat": "shield_amount", "per": 0.04, "costs": [1, 1, 2, 2]},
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
	{"id": "b3s", "kind": K_STAT, "branch": "kopru", "x": 12.0, "y": 2.5, "stat": "range", "per": 0.04, "costs": [1, 1, 2, 2]},
	{"id": "b3n", "kind": K_NOTABLE, "branch": "kopru", "x": 12.0, "y": 3.5, "icon": "crit_chance", "name": "Ruh Kılıcı", "fx": "ruh_kilici", "costs": [6],
		"desc": "Dolu kalkan, keskin kılıç.", "lines": [["up", "Kalkanın %s üstündeyken verdiğin hasar +%s", [["shield", PCT], ["dmg", PCT]]]]},
	{"id": "s1", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 1.0, "stat": "attack", "per": 2.5, "costs": [1, 1, 2, 2, 2]},
	{"id": "s2a", "kind": K_STAT, "branch": "saldiri", "x": 13.0, "y": 2.0, "stat": "atk_speed", "per": 0.03, "costs": [1, 1, 2, 2, 2]},
	{"id": "s2b", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 2.0, "stat": "crit_chance", "per": 0.015, "costs": [1, 1, 2, 2, 2]},
	{"id": "s2c", "kind": K_STAT, "branch": "saldiri", "x": 15.0, "y": 2.0, "stat": "crit_damage", "per": 0.04, "costs": [1, 1, 2, 2, 2]},
	{"id": "s3", "kind": K_NOTABLE, "branch": "saldiri", "x": 14.0, "y": 3.0, "icon": "damage", "name": "Kan Birikimi", "fx": "kan_birikimi", "costs": [5],
		"desc": "Öldürdükçe güçlenirsin.", "lines": [["up", "Her %s öldürmede kalıcı +%s saldırı gücü (en fazla +%s)", [["kills", COUNT], ["ap", FLAT], ["max", FLAT]]]]},
	{"id": "s4a", "kind": K_FORK, "branch": "saldiri", "x": 13.0, "y": 4.0, "icon": "knockback", "name": "Ağır El", "fx": "agir_el", "ex": "s4b", "costs": [6],
		"desc": "Az ama sert vur.", "lines": [["up", "Verdiğin hasar +%s", [["dmg", PCT]]],
			["down", "Toplam Saldırı hızı -%s", [["atk_speed", PCT]]]]},
	{"id": "s4b", "kind": K_FORK, "branch": "saldiri", "x": 15.0, "y": 4.0, "icon": "fire_rate", "name": "Seri El", "fx": "seri_el", "ex": "s4a", "costs": [6],
		"desc": "Çok ve hızlı vur.", "lines": [["up", "Toplam Saldırı hızı +%s", [["atk_speed", PCT]]],
			["down", "Verdiğin hasar -%s", [["dmg", PCT]]]]},
	{"id": "s5", "kind": K_STAT, "branch": "saldiri", "x": 14.0, "y": 5.0, "stat": "shield_pen", "per": 0.02, "costs": [1, 1, 2, 2, 2]},
	{"id": "s6a", "kind": K_KEY, "branch": "saldiri", "x": 13.0, "y": 6.0, "icon": "damage", "name": "Cam Top", "fx": "cam_top", "ex": "s6b", "costs": [10],
		"desc": "Çok vurursun, çabuk düşersin.", "lines": [["up", "Verdiğin hasar +%s", [["dmg", PCT]]],
			["down", "Azami can -%s", [["hp", PCT]]]]},
	{"id": "s6b", "kind": K_KEY, "branch": "saldiri", "x": 15.0, "y": 6.0, "icon": "evo_reroll", "name": "Kızgınlık", "fx": "kizginlik", "ex": "s6a", "costs": [10],
		"desc": "Öldürdükçe hızlanırsın.", "lines": [["up", "Her öldürme %s sn boyunca saldırı hızı +%s, %s kez birikir", [["time", FLAT], ["atk_speed", PCT], ["stacks", COUNT]]]]},
]

const BRIDGE_LINKS := [["t2c", "b1s"], ["b1s", "c2a"], ["b1s", "b1n"], ["c2c", "b2s"], ["b2s", "k2a"], ["b2s", "b2n"],
	["k2c", "b3s"], ["b3s", "s2a"], ["b3s", "b3n"]]

static var _by_id: Dictionary = {}
static var _links: Array = []
static var _adj: Dictionary = {}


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


static func ids() -> Array:
	var out: Array = []
	for d: Dictionary in LIST:
		out.append(d["id"])
	return out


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


static func active() -> bool:
	if MetaProgress.path_override != "" or MetaProgress.GuardScript.dev_env(MetaProgress.ENV_PATH) != "":
		return true
	return DisplayServer.get_name() != "headless"


static func _ranks() -> Dictionary:
	return MetaProgress.load_all()["tree"]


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


static func max_level(id: String) -> int:
	return max_rank(id)


static func owned(id: String) -> bool:
	return rank(id) > 0


static func stat_at(id: String, r: int) -> float:
	var n: Dictionary = _raw(id)
	var per: float = float(n.get("per", 0.0))
	var pers: Array = n.get("pers", [])
	if pers.is_empty():
		return float(maxi(0, r)) * per
	var sum: float = 0.0
	for i in maxi(0, r):
		sum += float(pers[i]) if i < pers.size() else per
	return sum


static func stat_uneven(id: String) -> bool:
	return not (_raw(id).get("pers", []) as Array).is_empty()


static func bonus(stat: String) -> float:
	if not active():
		return 0.0
	var sum: float = 0.0
	for n: Dictionary in NODES:
		if str(n.get("stat", "")) == stat:
			sum += stat_at(str(n["id"]), rank(str(n["id"])))
	return sum


static func max_bonus(stat: String) -> float:
	var sum: float = 0.0
	for n: Dictionary in NODES:
		if str(n.get("stat", "")) == stat:
			sum += stat_at(str(n["id"]), (n["costs"] as Array).size())
	return sum


static func has_fx(fx: String) -> bool:
	if not active():
		return false
	for n: Dictionary in NODES:
		if str(n.get("fx", "")) == fx:
			return owned(str(n["id"]))
	return false


static func fx_value(fx: String, key: String) -> float:
	return float((FX.get(fx, {}) as Dictionary).get(key, 0.0))


static func fx_mult(fx: String) -> float:
	if not active():
		return 0.0
	for n: Dictionary in NODES:
		if str(n.get("fx", "")) == fx:
			var r: int = rank(str(n["id"]))
			if r <= 0:
				return 0.0
			return float(r) if bool(n.get("fx_per_rank", false)) else 1.0
	return 0.0


static func fx_if(fx: String, key: String) -> float:
	return fx_value(fx, key) * fx_mult(fx)


static func harvest_mult() -> float:
	return 1.0 + fx_if("ruh_hasadi", "gain")


static func next_cost(id: String) -> int:
	var r: int = rank(id)
	var costs: Array = _raw(id).get("costs", [])
	return int(costs[r]) if r < costs.size() else 0


static func total_cost(id: String) -> int:
	var sum: int = 0
	for c in _raw(id).get("costs", []):
		sum += int(c)
	return sum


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


static func xp_to_next(level: int) -> int:
	return XP_FIRST + XP_STEP * maxi(0, level)


static func xp_for_level(level: int) -> int:
	var l: int = maxi(0, level)
	return XP_FIRST * l + XP_STEP * l * (l - 1) / 2


static func level_cap() -> int:
	return MAX_LEVEL


static func level_for_xp(xp: int) -> int:
	var cap: int = level_cap()
	var l: int = 0
	while l < cap and xp >= xp_for_level(l + 1):
		l += 1
	return l


static func mastery_level() -> int:
	return level_for_xp(mastery_xp())


static func level_progress() -> Array:
	var xp: int = mastery_xp()
	var l: int = level_for_xp(xp)
	if l >= level_cap():
		return [l, 0, 0]
	return [l, xp - xp_for_level(l), xp_to_next(l)]


static func set_extra_points(n: int) -> void:
	extra_points = n


static func points_total() -> int:
	return mastery_level() * POINTS_PER_LEVEL + extra_points


static func points_free() -> int:
	return maxi(0, points_total() - points_spent())


static func excluded(id: String) -> bool:
	var ex: String = str(_raw(id).get("ex", ""))
	return ex != "" and owned(ex)


static func reachable(id: String) -> bool:
	if owned(id):
		return true
	for nb: String in neighbors(id):
		if owned(nb):
			return true
	return false


static func state(id: String) -> String:
	if id == "root":
		return "root"
	if rank(id) >= max_rank(id):
		return "max"
	if excluded(id):
		return "excl"
	if not reachable(id):
		return "lock"
	if gate_need(id) > 0:
		return "gate"
	return "can" if points_free() >= next_cost(id) else "poor"


static func gate_req(id: String) -> int:
	var n: Dictionary = _raw(id)
	var b: String = str(n.get("branch", ""))
	if b == "kok" or b == "kopru":
		return 0
	return int(ROW_GATE.get(int(float(n.get("y", 0.0))), 0))


static func gate_spent(id: String) -> int:
	return _below_in(_ranks(), id)


static func gate_need(id: String) -> int:
	return maxi(0, gate_req(id) - gate_spent(id))


static func _spent_on(ranks: Dictionary, id: String) -> int:
	var costs: Array = _raw(id).get("costs", [])
	var sum: int = 0
	for i in range(mini(int(ranks.get(id, 0)), costs.size())):
		sum += int(costs[i])
	return sum


static func _below_in(ranks: Dictionary, id: String) -> int:
	var n: Dictionary = _raw(id)
	var b: String = str(n.get("branch", ""))
	var y: float = float(n.get("y", 0.0))
	var sum: int = 0
	for k: String in ranks.keys():
		var o: Dictionary = _raw(k)
		if str(o.get("branch", "")) == b and float(o.get("y", 0.0)) < y:
			sum += _spent_on(ranks, k)
	return sum


static func _valid(ranks: Dictionary) -> bool:
	var seen: Dictionary = {"root": true}
	var queue: Array = ["root"]
	while not queue.is_empty():
		var cur: String = queue.pop_back()
		for nb: String in neighbors(cur):
			if not seen.has(nb) and int(ranks.get(nb, 0)) > 0:
				seen[nb] = true
				queue.append(nb)
	for k: String in ranks.keys():
		if int(ranks[k]) <= 0 or k == "root":
			continue
		if _raw(k).is_empty() or not seen.has(k):
			return false
		var ex: String = str(_raw(k).get("ex", ""))
		if ex != "" and int(ranks.get(ex, 0)) > 0:
			return false
		var req: int = gate_req(k)
		if req > 0 and _below_in(ranks, k) < req:
			return false
	return true


static func tree_fits(ranks: Dictionary, xp: int) -> bool:
	var spent: int = 0
	for k: String in ranks.keys():
		spent += _spent_on(ranks, k)
	return spent <= level_for_xp(xp) * POINTS_PER_LEVEL + extra_points and _valid(ranks)


static func can_buy(id: String) -> bool:
	return state(id) == "can"


static func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var data: Dictionary = MetaProgress.load_all()
	(data["tree"] as Dictionary)[id] = rank(id) + 1
	MetaProgress.commit(data)
	return true


static func can_refund(id: String) -> bool:
	if id == "root" or rank(id) <= 0:
		return false
	var after: Dictionary = _ranks().duplicate()
	after[id] = rank(id) - 1
	return _valid(after)


static func refund(id: String) -> bool:
	if not can_refund(id):
		return false
	var data: Dictionary = MetaProgress.load_all()
	var tree: Dictionary = data["tree"]
	var r: int = rank(id) - 1
	if r <= 0:
		tree.erase(id)
	else:
		tree[id] = r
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


static func reset_all() -> int:
	if not can_reset():
		return -1
	var back: int = points_spent()
	var data: Dictionary = MetaProgress.load_all()
	data["tree"] = {}
	MetaProgress.commit(data)
	return back


static func buyable_count() -> int:
	var n: int = 0
	for id: String in node_ids():
		if can_buy(id):
			n += 1
	return n


static func format_value(id: String, v: float) -> String:
	var d: Dictionary = def(id)
	match str(d.get("unit", FLAT)):
		PCT:
			return "+%%%s" % _trim(v * 100.0)
		COUNT:
			return "+%d" % int(round(v))
	return "+%s" % _trim(v)


static func _fx_text(fx: String, key: String, unit: String) -> String:
	var v: float = fx_value(fx, key)
	if unit == PCT:
		return "%%%s" % _trim(v * 100.0)
	if unit == COUNT:
		return str(int(round(v)))
	return _trim(v)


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
	if bool(n.get("fx_per_rank", false)) and max_rank(id) > 1:
		out.append(["note", Loc.t("Geliştirme %d/%d") % [rank(id), max_rank(id)]])
	return out


static func _trim(v: float) -> String:
	var s: String = "%.2f" % v
	while s.contains(".") and (s.ends_with("0") or s.ends_with(".")):
		s = s.substr(0, s.length() - 1)
	return s
