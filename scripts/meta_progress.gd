extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const DEFAULT_PATH := "user://meta.cfg"
const ENV_PATH := "LILSLAYERS_META_PATH"
## Geliştirici/test kısayolu: ortam değişkeni "1" ise her şey açık (iki süreçli MP denetimleri, elle test). Kayıt dosyasına yazılmaz.
const ENV_UNLOCK_ALL := "LILSLAYERS_UNLOCK_ALL"
static var path_override: String = ""
static var unlock_all_override: bool = false
static var debug_open: bool = false
static var content_open: bool = false

const CHAR := "char"
const TREE_SEC := "tree_c"
const PATH_SEC := "path_c"
const WEAPON := "weapon"
const PET := "pet"
const SPIRIT := "spirit"
const KINDS := [CHAR, WEAPON, PET, SPIRIT]
const KIND_LABELS := {CHAR: "Karakter", WEAPON: "Başlangıç Silahı", PET: "Evcil Hayvan", SPIRIT: "Ruhani Yetenek"}

const CURRENCY_NAME := "Ruh Kıymığı"

const SHARDS_FIRST_TIER := 5
const SHARDS_TIER_STEP := 1
const SHARDS_PER_MINUTE := 2
const SHARDS_PER_LAYER := 10
const SHARDS_VICTORY := 150
const SHARDS_ACHIEVEMENT := 25
const MIN_RUN_SECONDS := 30.0
const MASTERY_PER_SHARD := 10
const META_UPGRADES_PATH := "res://scripts/meta_upgrades.gd"
const ProgressResetScript := preload("res://scripts/progress_reset.gd")
const SecureCfgScript := preload("res://scripts/security/secure_cfg.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")
const GuardScript := preload("res://scripts/security/security_guard.gd")

const STARTERS := {
	CHAR: [1, 2, 4, 7, 5, 8, 9, 16, 17, 18, 19, 20],
	WEAPON: ["dagger", "tabanca", "yay", "uzunkilic", "pence", "boomerang", "fire_staff", "lightning_staff"],
	PET: ["kopek"],
	SPIRIT: ["para", "can", "adc", "tank"],
}

const PET_EGG := "yumurta"
const PET_EGG_COST := 150

const COSTS := {
	CHAR: {3: 250, 10: 350, 11: 350, 12: 350, 13: 400, 14: 400, 15: 450},
	WEAPON: {"tuftuf": 140, "tufek": 140, "arcane": 160, "crossbow": 160,
		"buz_asasi": 180, "fisek": 180, "topuz": 140, "gokkusagi": 180, "mizrak": 160, "kalkan": 160, "mincika": 160, "katana": 180, "yinyang": 180, "pompali": 160, "makineli": 160, "civi": 160},
	PET: {"kelebek": PET_EGG_COST, "peri": PET_EGG_COST, "slime": PET_EGG_COST, "hayalet": PET_EGG_COST,
		"uzayli": PET_EGG_COST, "araknea": PET_EGG_COST, "cin": PET_EGG_COST, "paskalya": PET_EGG_COST,
		"balon": PET_EGG_COST, "damla": PET_EGG_COST, "fok": PET_EGG_COST, "kaplumbaga": PET_EGG_COST, "ari": PET_EGG_COST, "penguen": PET_EGG_COST, "baykus": PET_EGG_COST, "ayi": PET_EGG_COST, "dovuscu": PET_EGG_COST},
	SPIRIT: {"taktik": 150, "savas_sevki": 200, "kalkan_bagi": 200, "toplayici": 150, "hucum": 200, "zaman": 200},
}

const KEY_COSTS := {
	CHAR: {11: ["ana", 3], 12: ["ana", 3], 15: ["bataklik", 3], 14: ["col", 3], 13: ["kis", 3]},
}
const KEY_MAPS := ["ana", "bataklik", "col", "kis"]
const MAP_KEYS := {"dort_kose": "ana", "col_ada": "col", "bataklik_ada": "bataklik", "kis_ada": "kis"}
const KEY_CAP := 999
const KeyIcon := preload("res://scripts/key_icon.gd")
const PetCatalogScript := preload("res://scripts/pet_catalog.gd")

static var _cache: Dictionary = {}
static var _cache_path: String = ""


static func set_path_override(p: String) -> void:
	path_override = p
	_cache.clear()


static func set_unlock_all(v: bool) -> void:
	unlock_all_override = v


static func set_debug_open(v: bool) -> void:
	debug_open = v


static func set_content_open(v: bool) -> void:
	content_open = v


static func _path() -> String:
	if path_override != "":
		return path_override
	var env: String = GuardScript.dev_env(ENV_PATH)
	return env if env != "" else DEFAULT_PATH


static func _all_unlocked() -> bool:
	return unlock_all_override or debug_open or content_open or GuardScript.dev_env(ENV_UNLOCK_ALL) == "1"


static func _defaults() -> Dictionary:
	return {"shards": 0, "total_earned": 0, "unlocked": {CHAR: [], WEAPON: [], PET: [], SPIRIT: []}, "upgrades": {}, "upgrade_spent": {}, "keys": {},
		"trees": {}, "paths": {}, "mastery_xp": 0, "cleared": [], "revealed": [], "story_seen": [], "diff_cleared": {}}


static func load_all() -> Dictionary:
	var p: String = _path()
	_reset_once_if_default(p)
	if p == _cache_path and not _cache.is_empty():
		return _cache.duplicate(true)
	var data: Dictionary = _defaults()
	var real_file: bool = p == DEFAULT_PATH
	var res: Dictionary = SecureCfgScript.load_cfg(p, "meta", real_file)
	var status: int = int(res["status"])
	var cfg: ConfigFile = res["cfg"]
	var loaded_ok: bool = status == SecureCfgScript.Status.OK or status == SecureCfgScript.Status.LEGACY
	var migrated: bool = false
	if loaded_ok:
		data["shards"] = maxi(0, int(cfg.get_value("meta", "shards", 0)))
		data["total_earned"] = maxi(0, int(cfg.get_value("meta", "total_earned", 0)))
		for kind: String in KINDS:
			var raw: Variant = cfg.get_value("unlocked", kind, [])
			var list: Array = []
			if raw is Array:
				for v in raw:
					list.append(int(v) if kind == CHAR else str(v))
			(data["unlocked"] as Dictionary)[kind] = list
		for sec: String in ["upgrades", "upgrade_spent"]:
			if cfg.has_section(sec):
				for k: String in cfg.get_section_keys(sec):
					(data[sec] as Dictionary)[k] = maxi(0, int(cfg.get_value(sec, k, 0)))
		if cfg.has_section("keys"):
			for k: String in cfg.get_section_keys("keys"):
				if KEY_MAPS.has(k):
					(data["keys"] as Dictionary)[k] = clampi(int(cfg.get_value("keys", k, 0)), 0, KEY_CAP)
		for mk: String in ["cleared", "revealed", "story_seen"]:
			var cl: Variant = cfg.get_value("maps", mk, [])
			if cl is Array or cl is PackedStringArray:
				for v in cl:
					if not (data[mk] as Array).has(str(v)):
						(data[mk] as Array).append(str(v))
		if cfg.has_section("diff_cleared"):
			for k: String in cfg.get_section_keys("diff_cleared"):
				if k != DIFF_MARK_KEY:
					(data["diff_cleared"] as Dictionary)[k] = clampi(int(cfg.get_value("diff_cleared", k, 0)), 0, DifficultyScript.COUNT - 1)
		else:
			for m in (data["cleared"] as Array):
				(data["diff_cleared"] as Dictionary)[str(m)] = DifficultyScript.NORMAL
			migrated = migrated or not (data["cleared"] as Array).is_empty()
		var legacy_tree: Dictionary = {}
		if cfg.has_section("tree"):
			for k: String in cfg.get_section_keys("tree"):
				legacy_tree[k] = clampi(int(cfg.get_value("tree", k, 0)), 0, 99)
		for sec: String in cfg.get_sections():
			if sec.begins_with(TREE_SEC) and sec.substr(TREE_SEC.length()).is_valid_int():
				var t: Dictionary = {}
				for k: String in cfg.get_section_keys(sec):
					t[k] = clampi(int(cfg.get_value(sec, k, 0)), 0, 99)
				(data["trees"] as Dictionary)[int(sec.substr(TREE_SEC.length()))] = t
			elif sec.begins_with(PATH_SEC) and sec.substr(PATH_SEC.length()).is_valid_int():
				var pk: Dictionary = {}
				for k: String in cfg.get_section_keys(sec):
					if k.begins_with("r") and k.substr(1).is_valid_int():
						pk[int(k.substr(1))] = str(cfg.get_value(sec, k, ""))
				(data["paths"] as Dictionary)[int(sec.substr(PATH_SEC.length()))] = pk
		var spent_old: int = 0
		for v in (data["upgrade_spent"] as Dictionary).values():
			spent_old += int(v)
		if spent_old > 0 or not (data["upgrades"] as Dictionary).is_empty():
			data["shards"] = int(data["shards"]) + spent_old
			data["upgrades"] = {}
			data["upgrade_spent"] = {}
			migrated = true
		if cfg.has_section_key("meta", "mastery_xp"):
			data["mastery_xp"] = maxi(0, int(cfg.get_value("meta", "mastery_xp", 0)))
		else:
			data["mastery_xp"] = int(data["total_earned"]) * MASTERY_PER_SHARD
			migrated = migrated or int(data["mastery_xp"]) > 0
		if not GuardScript.dev_allowed() and int(data["mastery_xp"]) > int(data["total_earned"]) * MASTERY_PER_SHARD:
			GuardScript.report("ustalık puanı kazanımı aşıyor (%d > %d)" % [int(data["mastery_xp"]), int(data["total_earned"]) * MASTERY_PER_SHARD], false)
			data["mastery_xp"] = int(data["total_earned"]) * MASTERY_PER_SHARD
		if not GuardScript.dev_allowed() and int(data["shards"]) > int(data["total_earned"]):
			GuardScript.report("kıymık bakiyesi kazanımı aşıyor (%d > %d)" % [int(data["shards"]), int(data["total_earned"])], false)
			data["shards"] = int(data["total_earned"])
		var mu: GDScript = load("res://scripts/meta_upgrades.gd")
		if not legacy_tree.is_empty():
			migrated = true
			var chars: GDScript = load("res://scripts/characters.gd")
			for cid in (chars.get("DEFS") as Dictionary).keys():
				if not (data["trees"] as Dictionary).has(int(cid)) and bool(mu.call("tree_fits", legacy_tree, int(data["mastery_xp"]), int(cid))):
					(data["trees"] as Dictionary)[int(cid)] = legacy_tree.duplicate()
		for cid: int in (data["trees"] as Dictionary).keys():
			var t2: Dictionary = (data["trees"] as Dictionary)[cid]
			if not t2.is_empty() and not bool(mu.call("tree_fits", t2, int(data["mastery_xp"]), cid)):
				(data["trees"] as Dictionary)[cid] = {}
				migrated = true
		for cid: int in (data["paths"] as Dictionary).keys():
			(data["paths"] as Dictionary)[cid] = mu.call("path_clean", (data["paths"] as Dictionary)[cid], int(data["mastery_xp"]))
	_cache = data
	_cache_path = p
	if (real_file and loaded_ok and (status == SecureCfgScript.Status.LEGACY or bool(res.get("restored", false)))) or migrated:
		_save(data)
	return data.duplicate(true)


static func _reset_once_if_default(p: String) -> void:
	if p == DEFAULT_PATH and ProgressResetScript.ensure("meta", DEFAULT_PATH):
		_cache.clear()


static func _save(data: Dictionary) -> void:
	_reset_once_if_default(_path())
	if GuardScript.tampered:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", int(data["shards"]))
	cfg.set_value("meta", "total_earned", int(data["total_earned"]))
	cfg.set_value("meta", "mastery_xp", int(data.get("mastery_xp", 0)))
	var trees: Dictionary = data.get("trees", {})
	for cid in trees.keys():
		var t: Dictionary = trees[cid]
		for k: String in t.keys():
			if int(t[k]) > 0:
				cfg.set_value(TREE_SEC + str(int(cid)), k, int(t[k]))
	var paths: Dictionary = data.get("paths", {})
	for cid in paths.keys():
		for row in (paths[cid] as Dictionary).keys():
			if str(paths[cid][row]) != "":
				cfg.set_value(PATH_SEC + str(int(cid)), "r%d" % int(row), str(paths[cid][row]))
	for kind: String in KINDS:
		cfg.set_value("unlocked", kind, (data["unlocked"] as Dictionary)[kind])
	for sec: String in ["upgrades", "upgrade_spent"]:
		for k: String in (data[sec] as Dictionary).keys():
			if int((data[sec] as Dictionary)[k]) > 0:
				cfg.set_value(sec, k, int((data[sec] as Dictionary)[k]))
	for k: String in (data.get("keys", {}) as Dictionary).keys():
		if int((data["keys"] as Dictionary)[k]) > 0:
			cfg.set_value("keys", k, int((data["keys"] as Dictionary)[k]))
	for mk: String in ["cleared", "revealed", "story_seen"]:
		if not (data.get(mk, []) as Array).is_empty():
			cfg.set_value("maps", mk, (data[mk] as Array).duplicate())
	cfg.set_value("diff_cleared", DIFF_MARK_KEY, 1)
	var dc: Dictionary = data.get("diff_cleared", {})
	for mid: String in dc.keys():
		cfg.set_value("diff_cleared", mid, int(dc[mid]))
	SecureCfgScript.save_cfg(cfg, _path(), "meta", _path() == DEFAULT_PATH)
	_cache = data.duplicate(true)
	_cache_path = _path()


static func commit(data: Dictionary) -> void:
	_save(data)


static func shards() -> int:
	return int(load_all()["shards"])


static func tree_of(data: Dictionary, char_id: int) -> Dictionary:
	return (data.get("trees", {}) as Dictionary).get(char_id, {})


static func path_of(data: Dictionary, char_id: int) -> Dictionary:
	return (data.get("paths", {}) as Dictionary).get(char_id, {})


static func mastery_xp() -> int:
	return int(load_all().get("mastery_xp", 0))


static func is_starter(kind: String, key: Variant) -> bool:
	return (STARTERS.get(kind, []) as Array).has(key)


static func is_unlocked(kind: String, key: Variant) -> bool:
	if _all_unlocked() or is_starter(kind, key):
		return true
	if not (COSTS.get(kind, {}) as Dictionary).has(key):
		return true
	return ((load_all()["unlocked"] as Dictionary)[kind] as Array).has(key)


static func cost(kind: String, key: Variant) -> int:
	return int((COSTS.get(kind, {}) as Dictionary).get(key, 0))


static func key_cost(kind: String, key: Variant) -> Dictionary:
	var row: Variant = (KEY_COSTS.get(kind, {}) as Dictionary).get(key, null)
	if row == null:
		return {}
	return {"map": str((row as Array)[0]), "count": int((row as Array)[1])}


static func can_afford(kind: String, key: Variant) -> bool:
	if shards() < cost(kind, key):
		return false
	var kc: Dictionary = key_cost(kind, key)
	return kc.is_empty() or keys(str(kc["map"])) >= int(kc["count"])


static func can_buy(kind: String, key: Variant) -> bool:
	if kind == PET:
		return false
	return not is_unlocked(kind, key) and can_afford(kind, key)


static func buy(kind: String, key: Variant) -> bool:
	if kind == PET or is_unlocked(kind, key) or not (COSTS.get(kind, {}) as Dictionary).has(key):
		return false
	var data: Dictionary = load_all()
	var price: int = cost(kind, key)
	if int(data["shards"]) < price:
		return false
	var kc: Dictionary = key_cost(kind, key)
	if not kc.is_empty():
		var have: int = int((data["keys"] as Dictionary).get(str(kc["map"]), 0))
		if have < int(kc["count"]):
			return false
		(data["keys"] as Dictionary)[str(kc["map"])] = have - int(kc["count"])
	data["shards"] = int(data["shards"]) - price
	((data["unlocked"] as Dictionary)[kind] as Array).append(key)
	_save(data)
	return true


static func lock_text(kind: String, key: Variant) -> String:
	if kind == PET:
		return Loc.t("Kilitli - Sürpriz Yumurta'dan çıkar (Ruh Mağazası)")
	var kc: Dictionary = key_cost(kind, key)
	if kc.is_empty():
		return Loc.t("Kilitli - %d %s (Ruh Mağazası)") % [cost(kind, key), CURRENCY_NAME]
	return Loc.t("Kilitli - %d %s + %d %s (Ruh Mağazası)") % [cost(kind, key), CURRENCY_NAME, int(kc["count"]), KeyIcon.display_name(str(kc["map"]))]


static func locked_items() -> Array:
	var out: Array = []
	for kind: String in KINDS:
		var ids: Array = (COSTS[kind] as Dictionary).keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool:
			return cost(kind, a) < cost(kind, b) or (cost(kind, a) == cost(kind, b) and str(a) < str(b)))
		for k in ids:
			if kind == PET and not PetCatalogScript.is_playable(str(k)):
				continue
			var kc: Dictionary = key_cost(kind, k)
			out.append({"kind": kind, "key": k, "cost": cost(kind, k),
					"key_map": str(kc.get("map", "")), "key_count": int(kc.get("count", 0))})
	return out


static func egg_pool() -> Array:
	var out: Array = []
	for k: Variant in (COSTS[PET] as Dictionary).keys():
		if PetCatalogScript.is_playable(str(k)) and not is_unlocked(PET, k):
			out.append(str(k))
	return out


static func can_buy_egg() -> bool:
	return not egg_pool().is_empty() and shards() >= PET_EGG_COST


static func buy_egg(pick: int = -1) -> String:
	var pool: Array = egg_pool()
	if pool.is_empty():
		return ""
	var data: Dictionary = load_all()
	if int(data["shards"]) < PET_EGG_COST:
		return ""
	var got: String = str(pool[posmod(pick, pool.size()) if pick >= 0 else randi() % pool.size()])
	data["shards"] = int(data["shards"]) - PET_EGG_COST
	((data["unlocked"] as Dictionary)[PET] as Array).append(got)
	_save(data)
	return got


static func keys(map_id: String) -> int:
	return int((load_all()["keys"] as Dictionary).get(map_id, 0))


static func grant_keys(map_id: String, n: int) -> int:
	if n <= 0 or not KEY_MAPS.has(map_id):
		return keys(map_id)
	var data: Dictionary = load_all()
	var now: int = mini(KEY_CAP, int((data["keys"] as Dictionary).get(map_id, 0)) + n)
	(data["keys"] as Dictionary)[map_id] = now
	_save(data)
	return now


static func map_open_all() -> bool:
	return _all_unlocked()


static func map_revealed(map_id: String) -> bool:
	return (load_all().get("revealed", []) as Array).has(map_id)


static func mark_map_revealed(map_id: String) -> void:
	if map_id == "" or map_revealed(map_id):
		return
	var data: Dictionary = load_all()
	(data["revealed"] as Array).append(map_id)
	_save(data)


static func story_seen(map_id: String) -> bool:
	return (load_all().get("story_seen", []) as Array).has(map_id)


static func mark_story_seen(map_id: String) -> void:
	if map_id == "" or story_seen(map_id):
		return
	var data: Dictionary = load_all()
	if not data.has("story_seen"):
		data["story_seen"] = []
	(data["story_seen"] as Array).append(map_id)
	_save(data)


static func map_cleared(map_id: String) -> bool:
	return (load_all().get("cleared", []) as Array).has(map_id)


const DIFF_MARK_KEY := "_v"


static func best_difficulty_cleared(map_id: String) -> int:
	return int((load_all().get("diff_cleared", {}) as Dictionary).get(map_id, -1))


static func highest_open_difficulty(map_id: String) -> int:
	if _all_unlocked():
		return DifficultyScript.COUNT - 1
	return DifficultyScript.highest_open(best_difficulty_cleared(map_id))


static func mark_difficulty_cleared(map_id: String, level: int) -> void:
	if map_id == "":
		return
	var lv: int = DifficultyScript.clamp_id(level)
	if lv <= best_difficulty_cleared(map_id):
		return
	var data: Dictionary = load_all()
	(data["diff_cleared"] as Dictionary)[map_id] = lv
	_save(data)


static func mark_map_cleared(map_id: String) -> void:
	if map_id == "" or map_cleared(map_id):
		return
	var data: Dictionary = load_all()
	(data["cleared"] as Array).append(map_id)
	_save(data)


static func tier_shards(tier: int) -> int:
	var t: int = maxi(0, tier)
	return t * SHARDS_FIRST_TIER + SHARDS_TIER_STEP * t * (t - 1) / 2


static func shards_for_run(s: Dictionary) -> int:
	if float(s.get("time", 0.0)) < MIN_RUN_SECONDS:
		return 0
	var minutes: int = int(float(s.get("time", 0.0)) / 60.0)
	return tier_shards(int(s.get("tier", 0))) + minutes * SHARDS_PER_MINUTE \
			+ maxi(0, int(s.get("layer", 0))) * SHARDS_PER_LAYER


static func run_marks(s: Dictionary) -> Dictionary:
	if float(s.get("time", 0.0)) < MIN_RUN_SECONDS:
		return {"tier": 0, "layer": 0, "min": 0}
	return {"tier": maxi(0, int(s.get("tier", 0))), "layer": maxi(0, int(s.get("layer", 0))), "min": int(float(s.get("time", 0.0)) / 60.0)}


static func gain_parts(old_m: Dictionary, new_m: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dm: int = int(new_m.get("min", 0)) - int(old_m.get("min", 0))
	if dm > 0:
		out.append({"kind": "time", "n": dm, "amount": dm * SHARDS_PER_MINUTE})
	for l in range(int(old_m.get("layer", 0)) + 1, int(new_m.get("layer", 0)) + 1):
		out.append({"kind": "layer", "n": l, "amount": SHARDS_PER_LAYER})
	for t in range(int(old_m.get("tier", 0)) + 1, int(new_m.get("tier", 0)) + 1):
		out.append({"kind": "tier", "n": t, "amount": tier_shards(t) - tier_shards(t - 1)})
	return out


static func _grant(amount: int) -> void:
	if amount <= 0:
		return
	var data: Dictionary = load_all()
	data["shards"] = int(data["shards"]) + amount
	data["total_earned"] = int(data["total_earned"]) + amount
	data["mastery_xp"] = int(data.get("mastery_xp", 0)) + amount * MASTERY_PER_SHARD
	_save(data)


static func _harvest(amount: int) -> int:
	if amount <= 0:
		return amount
	return int(round(float(amount) * harvest_mult()))


static func harvest_mult() -> float:
	var mu: Variant = load(META_UPGRADES_PATH)
	return float(mu.harvest_mult()) if mu != null else 1.0


static func bank_run(summary: Dictionary, already_banked: int) -> int:
	var total: int = shards_for_run(summary)
	if total > already_banked:
		_grant(_harvest(total) - _harvest(already_banked))
		return total
	return already_banked


static func grant_victory() -> int:
	var amount: int = _harvest(SHARDS_VICTORY)
	_grant(amount)
	return amount


static func grant_contracts(shards: int) -> int:
	var amount: int = _harvest(maxi(0, shards))
	_grant(amount)
	return amount


static func grant_achievements(count: int) -> int:
	var amount: int = _harvest(maxi(0, count) * SHARDS_ACHIEVEMENT)
	_grant(amount)
	return amount
