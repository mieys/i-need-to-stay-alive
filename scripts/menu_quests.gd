extends RefCounted

const Loc := preload("res://scripts/localization.gd")
const SecureCfgScript: GDScript = preload("res://scripts/security/secure_cfg.gd")
const GuardScript: GDScript = preload("res://scripts/security/security_guard.gd")

const DEFAULT_PATH := "user://quests.cfg"
const ENV_PATH := "LILSLAYERS_QUESTS_PATH"
const TAG := "quests"
static var path_override: String = ""

const DAY := "day"
const WEEK := "week"
const PERIODS: Array[String] = [DAY, WEEK]

const KILLS := "kills"
const TIME := "time"
const BOSS := "boss"
const TIER := "tier"
const LEVEL := "level"
const RUNS := "runs"
const CHARS := "chars"
const VICTORY := "victory"
const TOTAL := "total"
const RUN := "run"

const COUNTED_RUN_SECONDS := 180.0
const PAID_KEEP := 80
const SECTIONS: Array[String] = ["progress", "ready", "paid"]

const DAY_SHARDS: Array[int] = [15, 20, 30]
const WEEK_SHARDS: Array[int] = [60, 80, 100]

const DAY_SETS: Array = [
	[[RUNS, TOTAL, 2], [KILLS, RUN, 350], [BOSS, TOTAL, 1]],
	[[TIME, TOTAL, 900], [LEVEL, RUN, 15], [KILLS, TOTAL, 900]],
	[[KILLS, TOTAL, 400], [TIME, RUN, 600], [TIER, RUN, 6]],
	[[LEVEL, RUN, 12], [KILLS, TOTAL, 700], [TIME, RUN, 900]],
	[[RUNS, TOTAL, 2], [TIER, RUN, 4], [KILLS, TOTAL, 900]],
	[[TIME, TOTAL, 900], [KILLS, RUN, 300], [BOSS, TOTAL, 1]],
	[[KILLS, TOTAL, 400], [TIER, RUN, 5], [TIME, TOTAL, 1800]],
	[[LEVEL, RUN, 12], [TIME, RUN, 600], [KILLS, RUN, 500]],
]

const WEEK_SETS: Array = [
	[[RUNS, TOTAL, 7], [KILLS, TOTAL, 4000], [BOSS, TOTAL, 5]],
	[[TIME, TOTAL, 5400], [CHARS, TOTAL, 3], [TIER, RUN, 9]],
	[[KILLS, TOTAL, 3000], [LEVEL, RUN, 28], [TIME, RUN, 1200]],
	[[RUNS, TOTAL, 7], [CHARS, TOTAL, 4], [BOSS, TOTAL, 5]],
]


static func set_path_override(p: String) -> void:
	path_override = p


static func _path() -> String:
	if path_override != "":
		return path_override
	var env: String = GuardScript.dev_env(ENV_PATH)
	return env if env != "" else DEFAULT_PATH


static func local_now() -> int:
	return int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60


static func period_key(period: String, now: int) -> int:
	var day: int = floori(now / 86400.0)
	return day if period == DAY else floori((day + 3) / 7.0)


static func seconds_left(period: String, now: int) -> int:
	var next_day: int = period_key(DAY, now) + 1
	if period == WEEK:
		next_day = (period_key(WEEK, now) + 1) * 7 - 3
	return next_day * 86400 - now


static func left_text(period: String, now: int) -> String:
	var s: int = seconds_left(period, now)
	var days: int = floori(s / 86400.0)
	var hours: int = floori((s % 86400) / 3600.0)
	if days > 0:
		return Loc.t("%d gün %d sa") % [days, hours]
	return Loc.t("%d sa %d dk") % [hours, floori((s % 3600) / 60.0)]


static func defs(period: String, now: int) -> Array[Dictionary]:
	return defs_for_key(period, period_key(period, now))


static func defs_for_key(period: String, key: int) -> Array[Dictionary]:
	var sets: Array = DAY_SETS if period == DAY else WEEK_SETS
	var shards: Array[int] = DAY_SHARDS if period == DAY else WEEK_SHARDS
	var row: Array = sets[posmod(key, sets.size())]
	var out: Array[Dictionary] = []
	for i in row.size():
		var q: Array = row[i]
		out.append({"id": "%s%d_%d" % [period, key, i], "period": period, "kind": q[0], "mode": q[1], "target": q[2], "shards": shards[i]})
	return out


static func def_from_id(id: String) -> Dictionary:
	for period: String in PERIODS:
		if not id.begins_with(period):
			continue
		var parts: PackedStringArray = id.trim_prefix(period).split("_")
		if parts.size() == 2 and parts[0].is_valid_int():
			for d: Dictionary in defs_for_key(period, int(parts[0])):
				if str(d["id"]) == id:
					return d
	return {}


static func title_of(d: Dictionary) -> String:
	var single: bool = str(d["mode"]) == RUN
	match str(d["kind"]):
		KILLS:
			return Loc.t("BÜYÜK KIYIM") if single else Loc.t("SÜRÜ AVI")
		TIME:
			return Loc.t("GECEYİ ATLAT") if single else Loc.t("UZUN NÖBET")
		BOSS:
			return Loc.t("BOSS AVI")
		TIER:
			return Loc.t("DAHA İLERİ")
		LEVEL:
			return Loc.t("USTALIK SINAVI")
		RUNS:
			return Loc.t("YENİDEN YOLA")
		CHARS:
			return Loc.t("YENİ YÜZLER")
		VICTORY:
			return Loc.t("ZAFER YOLU")
	return ""


static func text_of(d: Dictionary) -> String:
	var n: int = int(d["target"])
	var single: bool = str(d["mode"]) == RUN
	match str(d["kind"]):
		KILLS:
			return (Loc.t("Tek koşuda %d yaratık öldür") if single else Loc.t("Toplam %d yaratık öldür")) % n
		TIME:
			var minutes: int = floori(n / 60.0)
			return (Loc.t("Tek koşuda %d dakika dayan") if single else Loc.t("Toplam %d dakika oyna")) % minutes
		BOSS:
			return Loc.t("%d boss öldür") % n
		TIER:
			return Loc.t("%d. kademeye ulaş") % n
		LEVEL:
			return Loc.t("Tek koşuda %d. seviyeye çık") % n
		RUNS:
			return Loc.t("%d koşu bitir (en az 3 dk)") % n
		CHARS:
			return Loc.t("%d farklı karakterle oyna") % n
		VICTORY:
			return Loc.t("Zafer kazan")
	return ""


static func hint_of(d: Dictionary) -> String:
	match str(d["kind"]):
		RUNS, CHARS:
			return Loc.t("En az 3 dakika süren koşular sayılır.")
	return ""


static func load_all(now: int = -1) -> Dictionary:
	var at: int = now if now >= 0 else local_now()
	var data: Dictionary = {"progress": {}, "ready": {}, "paid": {}}
	var res: Dictionary = SecureCfgScript.load_cfg(_path(), TAG, _path() == DEFAULT_PATH)
	var status: int = int(res["status"])
	if status != SecureCfgScript.Status.OK and status != SecureCfgScript.Status.LEGACY:
		return data
	var cfg: ConfigFile = res["cfg"]
	var live: Array = []
	for period: String in PERIODS:
		for d: Dictionary in defs(period, at):
			live.append(str(d["id"]))
	for sec: String in SECTIONS:
		if cfg.has_section(sec):
			for id: String in cfg.get_section_keys(sec):
				if sec != "progress" or live.has(id):
					(data[sec] as Dictionary)[id] = int(cfg.get_value(sec, id, 0))
	if bool(res.get("restored", false)):
		_save(data)
	return data


static func _save(data: Dictionary) -> void:
	if GuardScript.tampered:
		return
	var paid: Dictionary = data["paid"]
	var ids: Array = paid.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(paid[a]) > int(paid[b]))
	for id: String in ids.slice(PAID_KEEP):
		paid.erase(id)
	var cfg := ConfigFile.new()
	for sec: String in SECTIONS:
		for id: String in (data[sec] as Dictionary).keys():
			cfg.set_value(sec, id, data[sec][id])
	SecureCfgScript.save_cfg(cfg, _path(), TAG, _path() == DEFAULT_PATH)


static func is_done(data: Dictionary, d: Dictionary) -> bool:
	return is_ready(data, d) or (data["paid"] as Dictionary).has(str(d["id"]))


static func is_ready(data: Dictionary, d: Dictionary) -> bool:
	return (data["ready"] as Dictionary).has(str(d["id"]))


static func ready_defs(data: Dictionary, period: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in (data["ready"] as Dictionary):
		var d: Dictionary = def_from_id(id)
		if not d.is_empty() and str(d["period"]) == period:
			d["shards"] = int(data["ready"][id])
			out.append(d)
	return out


static func claim(id: String, now: int = -1) -> int:
	var at: int = now if now >= 0 else local_now()
	var data: Dictionary = load_all(at)
	var ready: Dictionary = data["ready"]
	if not ready.has(id):
		return 0
	var shards: int = int(ready[id])
	ready.erase(id)
	(data["paid"] as Dictionary)[id] = at
	_save(data)
	return 0 if (load_all(at)["ready"] as Dictionary).has(id) else shards


static func _bits(v: int) -> int:
	var n: int = 0
	while v > 0:
		n += v & 1
		v >>= 1
	return n


static func progress_of(data: Dictionary, d: Dictionary) -> int:
	if is_done(data, d):
		return int(d["target"])
	var raw: int = int((data["progress"] as Dictionary).get(str(d["id"]), 0))
	return mini(_bits(raw) if str(d["kind"]) == CHARS else raw, int(d["target"]))


static func frac(data: Dictionary, d: Dictionary) -> float:
	return clampf(float(progress_of(data, d)) / maxf(float(d["target"]), 1.0), 0.0, 1.0)


static func count_text(cur: int, d: Dictionary) -> String:
	if str(d["kind"]) == TIME:
		return "%d / %d %s" % [floori(cur / 60.0), floori(int(d["target"]) / 60.0), Loc.t("dk")]
	return "%d / %d" % [cur, int(d["target"])]


static func done_count(data: Dictionary, list: Array[Dictionary]) -> int:
	var n: int = 0
	for d: Dictionary in list:
		if is_done(data, d):
			n += 1
	return n


static func note_run(s: Dictionary, applied: Dictionary, ended: bool, now: int = -1) -> Dictionary:
	var at: int = now if now >= 0 else local_now()
	var cur: Dictionary = {KILLS: int(s.get("kills", 0)), TIME: int(float(s.get("time", 0.0))), BOSS: int(s.get("boss_kills", 0)),
			TIER: int(s.get("tier", 0)), LEVEL: int(s.get("level", 0))}
	var count_now: bool = ended and not bool(applied.get(RUNS, false)) and float(s.get("time", 0.0)) >= COUNTED_RUN_SECONDS
	var out: Dictionary = {"done": [], "shards": 0, "applied": {KILLS: cur[KILLS], TIME: cur[TIME], BOSS: cur[BOSS],
			RUNS: bool(applied.get(RUNS, false)) or ended}}
	var data: Dictionary = load_all(at)
	var progress: Dictionary = data["progress"]
	var changed: bool = false
	for period: String in PERIODS:
		for d: Dictionary in defs(period, at):
			if is_done(data, d):
				continue
			var id: String = str(d["id"])
			var kind: String = str(d["kind"])
			var before: int = int(progress.get(id, 0))
			var after: int = before
			if kind == RUNS:
				after = before + (1 if count_now else 0)
			elif kind == CHARS:
				after = before | (1 << clampi(int(s.get("char_id", 0)), 0, 62)) if count_now else before
			elif str(d["mode"]) == RUN:
				after = maxi(before, int(cur[kind]))
			else:
				after = before + maxi(0, int(cur[kind]) - int(applied.get(kind, 0)))
			if after == before:
				continue
			progress[id] = after
			changed = true
			if progress_of(data, d) >= int(d["target"]):
				(data["ready"] as Dictionary)[id] = int(d["shards"])
				(out["done"] as Array).append(d)
				out["shards"] = int(out["shards"]) + int(d["shards"])
	if changed:
		_save(data)
	return out
