extends RefCounted

const Loc := preload("res://scripts/localization.gd")
const SecureCfgScript: GDScript = preload("res://scripts/security/secure_cfg.gd")
const GuardScript: GDScript = preload("res://scripts/security/security_guard.gd")

const DEFAULT_PATH := "user://contracts.cfg"
const ENV_PATH := "LILSLAYERS_CONTRACTS_PATH"
const TAG := "contracts"
const MAP_PROFILES_PATH := "res://scripts/map_profiles.gd"
static var path_override: String = ""

const KILLS := "kills"
const TIME := "time"
const BOSS := "boss"
const VICTORY := "victory"
const TOTAL := "total"
const RUN := "run"
const SECTIONS: Array[String] = ["progress", "ready", "done"]

const DEFS: Array[Dictionary] = [
	{"id": "dk_kills", "map": "dort_kose", "kind": KILLS, "mode": TOTAL, "target": 300, "shards": 30},
	{"id": "dk_time", "map": "dort_kose", "kind": TIME, "mode": RUN, "target": 480, "shards": 30},
	{"id": "dk_boss", "map": "dort_kose", "kind": BOSS, "mode": TOTAL, "target": 3, "shards": 40},
	{"id": "dk_win", "map": "dort_kose", "kind": VICTORY, "mode": TOTAL, "target": 1, "shards": 60},
	{"id": "col_kills", "map": "col_ada", "kind": KILLS, "mode": TOTAL, "target": 500, "shards": 40},
	{"id": "col_time", "map": "col_ada", "kind": TIME, "mode": RUN, "target": 600, "shards": 40},
	{"id": "col_boss", "map": "col_ada", "kind": BOSS, "mode": TOTAL, "target": 4, "shards": 50},
	{"id": "col_win", "map": "col_ada", "kind": VICTORY, "mode": TOTAL, "target": 1, "shards": 80},
	{"id": "bat_kills", "map": "bataklik_ada", "kind": KILLS, "mode": TOTAL, "target": 700, "shards": 50},
	{"id": "bat_time", "map": "bataklik_ada", "kind": TIME, "mode": RUN, "target": 720, "shards": 50},
	{"id": "bat_boss", "map": "bataklik_ada", "kind": BOSS, "mode": TOTAL, "target": 5, "shards": 60},
	{"id": "bat_win", "map": "bataklik_ada", "kind": VICTORY, "mode": TOTAL, "target": 1, "shards": 100},
	{"id": "kis_kills", "map": "kis_ada", "kind": KILLS, "mode": TOTAL, "target": 900, "shards": 60},
	{"id": "kis_time", "map": "kis_ada", "kind": TIME, "mode": RUN, "target": 840, "shards": 60},
	{"id": "kis_boss", "map": "kis_ada", "kind": BOSS, "mode": TOTAL, "target": 6, "shards": 70},
	{"id": "kis_win", "map": "kis_ada", "kind": VICTORY, "mode": TOTAL, "target": 1, "shards": 120},
	{"id": "any_run_kills", "map": "", "kind": KILLS, "mode": RUN, "target": 300, "shards": 30},
	{"id": "any_kills", "map": "", "kind": KILLS, "mode": TOTAL, "target": 2000, "shards": 50},
	{"id": "any_boss", "map": "", "kind": BOSS, "mode": TOTAL, "target": 15, "shards": 60},
]


static func set_path_override(p: String) -> void:
	path_override = p


static func _path() -> String:
	if path_override != "":
		return path_override
	var env: String = GuardScript.dev_env(ENV_PATH)
	return env if env != "" else DEFAULT_PATH


static func _defaults() -> Dictionary:
	return {"progress": {}, "ready": {}, "done": {}}


static func load_all() -> Dictionary:
	var data: Dictionary = _defaults()
	var res: Dictionary = SecureCfgScript.load_cfg(_path(), TAG, _path() == DEFAULT_PATH)
	var status: int = int(res["status"])
	if status != SecureCfgScript.Status.OK and status != SecureCfgScript.Status.LEGACY:
		return data
	var cfg: ConfigFile = res["cfg"]
	for sec: String in SECTIONS:
		if cfg.has_section(sec):
			for id: String in cfg.get_section_keys(sec):
				(data[sec] as Dictionary)[id] = int(cfg.get_value(sec, id, 0))
	if bool(res.get("restored", false)):
		_save(data)
	return data


static func _save(data: Dictionary) -> void:
	if GuardScript.tampered:
		return
	var cfg := ConfigFile.new()
	for sec: String in SECTIONS:
		for id: String in (data.get(sec, {}) as Dictionary).keys():
			cfg.set_value(sec, id, data[sec][id])
	SecureCfgScript.save_cfg(cfg, _path(), TAG, _path() == DEFAULT_PATH)


static func def_of(id: String) -> Dictionary:
	for d: Dictionary in DEFS:
		if str(d["id"]) == id:
			return d
	return {}


static func map_name(map_id: String) -> String:
	if map_id == "":
		return Loc.t("Herhangi bir haritada")
	var mp: GDScript = load(MAP_PROFILES_PATH) as GDScript
	return str((mp.call("get_profile", map_id) as Dictionary).get("ad", map_id))


static func title_of(d: Dictionary) -> String:
	var n: int = int(d["target"])
	match str(d["kind"]):
		KILLS:
			return Loc.t("Avcı: %d yaratık") % n if str(d["mode"]) == TOTAL else Loc.t("Kıyım: tek koşuda %d yaratık") % n
		TIME:
			return Loc.t("Dayanıklı: %d dakika") % int(n / 60.0)
		BOSS:
			return Loc.t("Boss Avcısı: %d boss") % n
		VICTORY:
			return Loc.t("Hayatta Kal: zafer")
	return str(d["id"])


static func desc_of(d: Dictionary) -> String:
	var where: String = map_name(str(d["map"]))
	var n: int = int(d["target"])
	match str(d["kind"]):
		KILLS:
			if str(d["mode"]) == RUN:
				return Loc.t("%s tek koşuda %d yaratık öldür.") % [where, n]
			return Loc.t("%s toplam %d yaratık öldür.") % [where, n]
		TIME:
			return Loc.t("%s tek koşuda %d dakika hayatta kal.") % [where, int(n / 60.0)]
		BOSS:
			return Loc.t("%s toplam %d boss öldür.") % [where, n]
		VICTORY:
			return Loc.t("%s zafer kazan.") % where
	return ""


static func is_visible(d: Dictionary, open_maps: Array) -> bool:
	var m: String = str(d["map"])
	return m == "" or open_maps.has(m)


static func progress_of(data: Dictionary, id: String) -> int:
	return int((data["progress"] as Dictionary).get(id, 0))


static func is_done(data: Dictionary, id: String) -> bool:
	return is_ready(data, id) or (data["done"] as Dictionary).has(id)


static func is_ready(data: Dictionary, id: String) -> bool:
	return (data["ready"] as Dictionary).has(id)


static func claim(id: String) -> int:
	var data: Dictionary = load_all()
	var ready: Dictionary = data["ready"]
	if not ready.has(id):
		return 0
	var shards: int = int(ready[id])
	ready.erase(id)
	(data["done"] as Dictionary)[id] = int(Time.get_unix_time_from_system())
	_save(data)
	return 0 if (load_all()["ready"] as Dictionary).has(id) else shards


static func frac(data: Dictionary, d: Dictionary) -> float:
	if is_done(data, str(d["id"])):
		return 1.0
	return clampf(float(progress_of(data, str(d["id"]))) / maxf(float(d["target"]), 1.0), 0.0, 1.0)


static func count_text(data: Dictionary, d: Dictionary) -> String:
	var cur: int = mini(progress_of(data, str(d["id"])), int(d["target"]))
	if str(d["kind"]) == TIME:
		return "%d / %d %s" % [int(cur / 60.0), int(int(d["target"]) / 60.0), Loc.t("dk")]
	return "%d / %d" % [cur, int(d["target"])]


static func snapshot(s: Dictionary) -> Dictionary:
	return {"kills": int(s.get("kills", 0)), "time": int(float(s.get("time", 0.0))), "boss": int(s.get("boss_kills", 0))}


static func note_run(s: Dictionary, applied: Dictionary, victory_now: bool = false) -> Dictionary:
	var cur: Dictionary = snapshot(s)
	var map_id: String = str(s.get("map", ""))
	var give_win: bool = victory_now and not bool(applied.get("victory", false))
	var out: Dictionary = {"done": [], "shards": 0, "applied": {"kills": cur["kills"], "time": cur["time"], "boss": cur["boss"], "victory": bool(applied.get("victory", false)) or victory_now}}
	var data: Dictionary = load_all()
	var changed: bool = false
	for d: Dictionary in DEFS:
		var id: String = str(d["id"])
		var dm: String = str(d["map"])
		if is_done(data, id) or (dm != "" and dm != map_id):
			continue
		var kind: String = str(d["kind"])
		var before: int = progress_of(data, id)
		var now: int = before
		if kind == VICTORY:
			if give_win:
				now = before + 1
		elif str(d["mode"]) == RUN:
			now = maxi(before, int(cur[kind]))
		else:
			now = before + maxi(0, int(cur[kind]) - int(applied.get(kind, 0)))
		if now == before:
			continue
		(data["progress"] as Dictionary)[id] = now
		changed = true
		if now >= int(d["target"]):
			(data["ready"] as Dictionary)[id] = int(d["shards"])
			(out["done"] as Array).append(id)
			out["shards"] = int(out["shards"]) + int(d["shards"])
	if changed:
		_save(data)
	return out
