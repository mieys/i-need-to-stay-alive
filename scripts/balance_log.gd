extends RefCounted


const CharactersScript: GDScript = preload("res://scripts/characters.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const BALANCE_REV := 478
const SCHEMA := 1
const DIR_PATH := "user://balans"
const FILE_NAME := "kosular.jsonl"
const ENV_PATH := "LILSLAYERS_BALANCE_PATH"
const MAX_FILE_BYTES := 4 * 1024 * 1024
const MAX_RECORD_CHARS := 20000
const MAX_KEYS := 80

static var _src: String = ""
static var _dealt: Dictionary = {}
static var _taken: Dictionary = {}
static var _dealt_tier: Dictionary = {}
static var _taken_tier: Dictionary = {}
static var _tier_time: Dictionary = {}
static var _killer: String = ""
const SAMPLE_INTERVAL := 5.0
const MAX_DOWNS := 12
const MAX_STRUCTURE_ROWS := 40
static var _structures: Array = []
static var _downs: Array = []
static var _death_t: float = -1.0
static var _death_tier: int = 0
static var _got_weapons: Array = []
static var _got_items: Array = []
static var _seen_weapons: Dictionary = {}
static var _seen_items: Dictionary = {}
static var _next_sample: float = 0.0
static var _gold_kill: Array = [0, 0]
static var _gold_assist: Dictionary = {}
static var _sup_sent: int = 0
static var _gain: Dictionary = {}
static var _prevented: Dictionary = {}
static var _util: Dictionary = {}
static var _cc_until: Dictionary = {}
static var _windows: Dictionary = {}
const MAX_LAYER_ROWS := 80
static var _layers: Dictionary = {}
static var _taken_kind: String = ""
static var _wall_start_msec: int = 0
static var _boss_fights: Dictionary = {}


static var _final_dealt: Dictionary = {}
static var _final_gain: Dictionary = {}
static var _final_prevented: Dictionary = {}
static var _final_util: Dictionary = {}
static var _pressure: Dictionary = {}


static func reset() -> void:
	_src = ""
	_final_dealt = {}
	_final_gain = {}
	_final_prevented = {}
	_final_util = {}
	_dealt.clear()
	_taken.clear()
	_dealt_tier.clear()
	_taken_tier.clear()
	_tier_time.clear()
	_killer = ""
	_downs.clear()
	_death_t = -1.0
	_death_tier = 0
	_got_weapons.clear()
	_got_items.clear()
	_seen_weapons.clear()
	_seen_items.clear()
	_next_sample = 0.0
	_gold_kill = [0, 0]
	_gold_assist.clear()
	_sup_sent = 0
	_gain.clear()
	_prevented.clear()
	_util.clear()
	_cc_until.clear()
	_windows.clear()
	_layers.clear()
	_boss_fights.clear()
	_structures.clear()
	_pressure.clear()
	_taken_kind = ""
	_wall_start_msec = Time.get_ticks_msec()


static func note_structure(kind: String, idx: int) -> void:
	if _structures.size() < MAX_STRUCTURE_ROWS:
		_structures.append([_r1(GameManager.run_elapsed()), kind, idx])


static func set_taken_kind(kind: String) -> void:
	_taken_kind = kind


static func tag(source: StringName) -> void:
	_src = String(source)


static func tag_weapon(weapon: Variant) -> void:
	if weapon == null or (weapon is Object and not is_instance_valid(weapon)):
		_src = ""
		return
	if weapon != null and is_instance_valid(weapon) and weapon is Node and (weapon as Node).has_meta("shop_key"):
		_src = "w:" + str((weapon as Node).get_meta("shop_key"))
	else:
		_src = ""


static func take_src() -> String:
	var s: String = _src
	_src = ""
	return s


static func on_hit(source: String, amount: float, is_crit: bool, hits: int = 1) -> void:
	if amount <= 0.0:
		return
	var key: String = source if source != "" else "diger"
	var row: Array = _dealt.get(key, [0.0, 0, 0])
	row[0] += amount
	row[1] += hits
	if is_crit:
		row[2] += 1
	_dealt[key] = row
	if not _windows.is_empty():
		for w in _windows:
			if bool(_windows[w]):
				if key.begins_with("w:"):
					on_util(w, "during_w", amount)
			else:
				on_util(w, "during", amount)
	var t: int = GameManager.run_max_tier
	_dealt_tier[t] = float(_dealt_tier.get(t, 0.0)) + amount
	_maybe_sample()


static func on_taken(amount: float, source: Node) -> void:
	if amount <= 0.0:
		return
	var fam: String = _family_of(source)
	var key: String = fam if _taken_kind == "" else "%s:%s" % [fam, _taken_kind]
	_taken[key] = float(_taken.get(key, 0.0)) + amount
	_killer = fam
	var t: int = GameManager.run_max_tier
	_taken_tier[t] = float(_taken_tier.get(t, 0.0)) + amount
	_maybe_sample()


static func on_gain(source: String, heal_amount: float, shield_amount: float) -> void:
	if source == "" or (heal_amount <= 0.0 and shield_amount <= 0.0):
		return
	var row: Array = _gain.get(source, [0.0, 0.0])
	row[0] += maxf(heal_amount, 0.0)
	row[1] += maxf(shield_amount, 0.0)
	_gain[source] = row


static func on_prevented(source: String, amount: float) -> void:
	if source == "" or amount <= 0.0:
		return
	_prevented[source] = float(_prevented.get(source, 0.0)) + amount


static func on_util(source: String, metric: String, amount: float = 1.0) -> void:
	if source == "" or amount <= 0.0:
		return
	var row: Dictionary = _util.get(source, {})
	row[metric] = float(row.get(metric, 0.0)) + amount
	_util[source] = row


static func on_cc(source: String, kind: String, enemy: Object, duration: float) -> void:
	if source == "" or enemy == null or not is_instance_valid(enemy) or enemy.get("is_dead") == true:
		return
	if kind != "slow" and enemy.get("is_boss") == true:
		return
	var now: int = Time.get_ticks_msec()
	var key: String = "%d|%s|%s" % [enemy.get_instance_id(), source, kind]
	if now < int(_cc_until.get(key, 0)):
		return
	if _cc_until.size() > 4096:
		_cc_until.clear()
	_cc_until[key] = now + int(maxf(duration, 0.5) * 1000.0)
	on_util(source, kind, 1.0)


static func set_window(source: String, on: bool, weapons_only: bool) -> void:
	if on:
		_windows[source] = weapons_only
	elif _windows.has(source):
		_windows.erase(source)


static func util_snapshot() -> Dictionary:
	if _util.is_empty() and not _final_util.is_empty():
		return _final_util.duplicate(true)
	return _util.duplicate(true)


static func dealt_snapshot() -> Dictionary:
	if _dealt.is_empty() and not _final_dealt.is_empty():
		return _final_dealt.duplicate(true)
	return _dealt.duplicate(true)


static func gain_snapshot() -> Dictionary:
	if _gain.is_empty() and not _final_gain.is_empty():
		return _final_gain.duplicate(true)
	return _gain.duplicate(true)


static func prevented_snapshot() -> Dictionary:
	if _prevented.is_empty() and not _final_prevented.is_empty():
		return _final_prevented.duplicate()
	return _prevented.duplicate()


static func end_run_reset() -> void:
	var d: Dictionary = _dealt.duplicate(true)
	var g: Dictionary = _gain.duplicate(true)
	var p: Dictionary = _prevented.duplicate()
	var u: Dictionary = _util.duplicate(true)
	reset()
	_final_dealt = d
	_final_gain = g
	_final_prevented = p
	_final_util = u


static func on_kill_gold(amount: int, assist_kind: int) -> void:
	if amount <= 0:
		return
	if assist_kind <= 0:
		_gold_kill[0] += 1
		_gold_kill[1] += amount
	else:
		var row: Array = _gold_assist.get(assist_kind, [0, 0])
		row[0] += 1
		row[1] += amount
		_gold_assist[assist_kind] = row


static func note_support_sent() -> void:
	_sup_sent += 1


static func note_down(permanent: bool) -> void:
	var now: float = GameManager.run_elapsed()
	if _downs.size() < MAX_DOWNS:
		_downs.append([_r1(now), GameManager.run_max_tier])
	if permanent and _death_t < 0.0:
		_death_t = now
		_death_tier = GameManager.run_max_tier


static func _maybe_sample() -> void:
	var now: float = GameManager.run_elapsed()
	if now < _next_sample:
		return
	_next_sample = now + SAMPLE_INTERVAL
	sample_loadout()


static func sample_loadout() -> void:
	var now: float = _r1(GameManager.run_elapsed())
	_diff_owned(GameManager.owned_weapons, _seen_weapons, _got_weapons, now)
	_diff_owned(GameManager.owned_items, _seen_items, _got_items, now)


static func _diff_owned(owned: Array, seen: Dictionary, got: Array, now: float) -> void:
	var counts: Dictionary = {}
	for e in owned:
		if e is Dictionary:
			var k: String = str((e as Dictionary).get("key", ""))
			counts[k] = int(counts.get(k, 0)) + 1
	for k in counts:
		for _i in range(int(counts[k]) - int(seen.get(k, 0))):
			if got.size() < MAX_KEYS * 2:
				got.append([k, now])
	seen.clear()
	seen.merge(counts)


static func note_boss_spawn(id: String, team: int) -> void:
	if id == "" or _boss_fights.size() >= MAX_KEYS:
		return
	var rows: Array = _boss_fights.get(id, [])
	if rows.size() >= 12:
		return
	rows.append([_r1(GameManager.run_elapsed()), -1.0, maxi(1, team)])
	_boss_fights[id] = rows


static func note_boss_death(id: String) -> void:
	var rows: Array = _boss_fights.get(id, [])
	for r in rows:
		if float((r as Array)[1]) < 0.0:
			(r as Array)[1] = _r1(GameManager.run_elapsed())
			return


static func note_pressure(value: float) -> void:
	var t: int = GameManager.run_max_tier
	var row: Array = _pressure.get(t, [1.0, 1.0])
	row[0] = value
	row[1] = maxf(float(row[1]), value)
	_pressure[t] = row


static func _pressure_record() -> Dictionary:
	var out: Dictionary = {}
	for t in _pressure:
		out[str(t)] = [_r3(float(_pressure[t][0])), _r3(float(_pressure[t][1]))]
	return out


static func note_tier(tier: int) -> void:
	if not _tier_time.has(tier):
		_tier_time[tier] = GameManager.run_elapsed()


static func note_layer(layer: int, player: Node) -> void:
	if layer <= 0 or _layers.has(layer) or _layers.size() >= MAX_LAYER_ROWS:
		return
	var dealt: float = 0.0
	var taken: float = 0.0
	var ap: float = 0.0
	var hp: float = 0.0
	var atk: float = 0.0
	if player != null and is_instance_valid(player):
		dealt = _pf(player, "match_damage_dealt")
		taken = _pf(player, "match_damage_taken")
		ap = _pf(player, "damage_bonus")
		hp = _pf(player, "max_health")
		if player.has_method("get_attack_speed_bonus_percent"):
			atk = float(player.call("get_attack_speed_bonus_percent"))
	_layers[layer] = [_r1(GameManager.run_elapsed()), GameManager.run_kills, GameManager.team_level, _r1(dealt), _r1(taken), _r1(ap), _r1(hp),
			_r1(atk), GameManager.owned_items.size()]


static func _pf(obj: Object, prop: String) -> float:
	if obj == null or not (prop in obj):
		return 0.0
	var v: Variant = obj.get(prop)
	return float(v) if (v is float or v is int) else 0.0


static func _r3(x: float) -> float:
	return snappedf(x, 0.001)


static func player_stats(player: Node) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {}
	var atk: float = 0.0
	var atk_over: float = 0.0
	if player.has_method("get_attack_speed_bonus_percent"):
		atk = float(player.call("get_attack_speed_bonus_percent"))
	if player.has_method("get_attack_speed_overflow_percent"):
		atk_over = float(player.call("get_attack_speed_overflow_percent"))
	var exp_raw: float = _pf(player, "exp_gain_percent")
	return {
		"ap": _r1(_pf(player, "damage_bonus")),
		"atk": _r1(atk),
		"atk_over": _r1(atk_over),
		"crit_c": _r3(_pf(player, "crit_chance_bonus")),
		"crit_d": _r3(_pf(player, "crit_damage_bonus")),
		"hp": _r1(_pf(player, "max_health")),
		"regen": _r1(_pf(player, "heal_regen_card_bonus") + _pf(player, "item_health_regen")),
		"shield": _r1(_pf(player, "item_shield_max")),
		"shield_pct": _r3(_pf(player, "shield_max_percent")),
		"dodge": _r3(_pf(player, "dodge_chance")),
		"pen": _r3(_pf(player, "shield_pen_percent")),
		"exp": _r3(exp_raw),
		"exp_eff": _r3(GameManager.effective_exp_gain(exp_raw)),
		"luck": _r1(_pf(player, "luck")),
		"cdr": _r3(_pf(player, "cooldown_reduction_percent")),
		"ls": _r3(_pf(player, "lifesteal_percent")),
		"heal_pow": _r3(_pf(player, "heal_shield_power")),
		"spd": _r3(_pf(player, "speed_card_percent")),
		"range": _r3(_pf(player, "weapon_range_bonus")),
	}


static func cards_record(player: Node) -> Dictionary:
	var out: Dictionary = {}
	if player == null or not is_instance_valid(player) or not ("upgrade_log" in player):
		return out
	for e in (player.get("upgrade_log") as Array):
		if not (e is Array) or (e as Array).size() < 2:
			continue
		var id: String = str(e[0])
		if not out.has(id) and out.size() >= MAX_KEYS:
			continue
		var row: Array = out.get(id, [0, 0, 0, 0])
		var t: int = clampi(int(e[1]), 1, 4)
		row[t - 1] = int(row[t - 1]) + 1
		out[id] = row
	return out


static func _layers_record() -> Dictionary:
	var out: Dictionary = {}
	for l in _layers:
		out[str(l)] = (_layers[l] as Array).duplicate()
	return out


static func _family_of(source: Node) -> String:
	if source == null or not is_instance_valid(source):
		return "?"
	if source.has_method("creature_family"):
		var f: String = str(source.call("creature_family"))
		if f != "":
			return ("elit_" if source.get("is_elite") == true else "") + f
	var scr: Script = source.get_script()
	if scr != null:
		return str(scr.resource_path.get_file().get_basename())
	return source.name


static func _enabled() -> bool:
	return disabled_reason() == ""


static func disabled_reason() -> String:
	if MapProfilesScript.is_test_map():
		return "test haritası (madde 731)"
	if GameManager.debug_mode_unlocked:
		return "debug modu açık (GameManager.debug_mode_unlocked)"
	if DisplayServer.get_name() == "headless" and OS.get_environment(ENV_PATH) == "":
		return "headless ve %s verilmedi" % ENV_PATH
	return ""


static func _file_path() -> String:
	var env: String = OS.get_environment(ENV_PATH)
	return env if env != "" else DIR_PATH.path_join(FILE_NAME)


static func _top(d: Dictionary, n: int) -> Dictionary:
	if d.size() <= n:
		return d
	var keys: Array = d.keys()
	keys.sort_custom(func(a, b): return _scalar(d[a]) > _scalar(d[b]))
	var out: Dictionary = {}
	for i in n:
		out[keys[i]] = d[keys[i]]
	return out


static func _scalar(v: Variant) -> float:
	return float((v as Array)[0]) if v is Array else float(v)


static func _r1(x: float) -> float:
	return snappedf(x, 0.1)


static func build_record(player: Node, summary: Dictionary, kind: String) -> Dictionary:
	var by_src: Dictionary = {}
	for k in _top(_dealt, MAX_KEYS):
		var row: Array = _dealt[k]
		by_src[k] = [_r1(row[0]), row[1], row[2]]
	var taken: Dictionary = {}
	for k in _top(_taken, MAX_KEYS):
		taken[k] = _r1(_taken[k])
	var dealt_tier: Dictionary = {}
	for t in _dealt_tier:
		dealt_tier[str(t)] = _r1(_dealt_tier[t])
	var taken_tier: Dictionary = {}
	for t in _taken_tier:
		taken_tier[str(t)] = _r1(_taken_tier[t])
	var tier_time: Dictionary = {}
	for t in _tier_time:
		tier_time[str(t)] = _r1(_tier_time[t])
	var gain: Dictionary = {}
	for k in _top(_gain, MAX_KEYS):
		gain[k] = [_r1(_gain[k][0]), _r1(_gain[k][1])]
	var prevented: Dictionary = {}
	for k in _top(_prevented, MAX_KEYS):
		prevented[k] = _r1(_prevented[k])
	var weapons: Array = []
	for e in GameManager.owned_weapons:
		if not (e is Dictionary):
			continue
		var w: Dictionary = {"k": str(e.get("key", "")), "l": int(e.get("level", 1))}
		var ench: Variant = e.get("enchant", {})
		if ench is Dictionary and not (ench as Dictionary).is_empty():
			w["tr"] = str((ench as Dictionary).get("id", ""))
			w["up"] = ((ench as Dictionary).get("ups", []) as Array).size()
			if EnchantDefs.plus_count(ench as Dictionary) > 0:
				w["pl"] = EnchantDefs.plus_count(ench as Dictionary)
		weapons.append(w)
	var items: Array = []
	for e in GameManager.owned_items:
		if e is Dictionary:
			items.append(str((e as Dictionary).get("key", "")))
	sample_loadout()
	var shield_key: String = ShieldEnchantDefs.owned_type()
	var shield_ups: Array = []
	for u in GameManager.shield_enchant_ups:
		shield_ups.append(int(u))
	var evo: Array = []
	var dealt_total: float = 0.0
	var taken_total: float = 0.0
	var max_hp: float = 0.0
	if player != null and is_instance_valid(player):
		if player.has_method("get_skill_evolution_ids"):
			for id in player.get_skill_evolution_ids():
				evo.append(str(id))
		dealt_total = float(player.get("match_damage_dealt"))
		taken_total = float(player.get("match_damage_taken"))
		max_hp = float(player.get("max_health"))
	var peers: int = 1
	if NetworkManager.is_multiplayer_active and multiplayer_peer_count() > 0:
		peers = multiplayer_peer_count()
	return {
		"schema": SCHEMA,
		"rev": BALANCE_REV,
		"unlock": GameManager.content_unlock_mode,
		"run_id": "%d-%d" % [Time.get_unix_time_from_system(), randi() % 1000000],
		"when": Time.get_datetime_string_from_system(true),
		"player": NetworkManager.local_player_name if NetworkManager.local_player_name != "" else "solo",
		"kind": kind,
		"char": int(summary.get("char_id", 0)),
		"char_name": str(CharactersScript.get_def_raw(int(summary.get("char_id", 0))).get("name", "?")),
		"solo": bool(summary.get("solo", true)),
		"team": peers,
		"time": _r1(float(summary.get("time", 0.0))),
		"wall": _wall_seconds(),
		"end_reason": _end_reason(summary),
		"map": MapProfilesScript.current_id(),
		"boss_fights": _boss_fights.duplicate(true),
		"structures": _structures.duplicate(true),
		"keys": GameManager.run_keys.duplicate(),
		"tier": int(summary.get("tier", 1)),
		"layer": int(summary.get("layer", 0)),
		"kills": int(summary.get("kills", 0)),
		"level": int(summary.get("level", 1)),
		"victory": bool(summary.get("victory", false)),
		"dead": GameManager.is_game_over,
		"killer": _killer,
		"max_hp": _r1(max_hp),
		"dealt": _r1(dealt_total),
		"taken": _r1(taken_total),
		"weapons": weapons,
		"items": items,
		"evo": evo,
		"by_src": by_src,
		"gain": gain,
		"prevented": prevented,
		"taken_by": taken,
		"dealt_tier": dealt_tier,
		"taken_tier": taken_tier,
		"tier_time": tier_time,
		"pressure": _pressure_record(),
		"difficulty": GameManager.difficulty,
		"shield": shield_key,
		"shield_ups": shield_ups,
		"pet": str(GameManager.selected_pet),
		"spirit": str(GameManager.selected_spiritual),
		"downs": _downs.duplicate(),
		"death_t": _r1(_death_t) if _death_t >= 0.0 else -1.0,
		"death_tier": _death_tier,
		"got_weapons": _got_weapons.duplicate(),
		"got_items": _got_items.duplicate(),
		"gold_kill": _gold_kill.duplicate(),
		"gold_assist": _assist_record(),
		"sup_sent": _sup_sent,
		"stats": player_stats(player),
		"cards": cards_record(player),
		"layers": _layers_record(),
		"affinity": _affinity_record(player),
	}


static func _affinity_record(player: Node) -> Dictionary:
	var s: Script = load("res://scripts/build_affinity.gd")
	return s.summary(s.profile(player)) if s != null else {}


static func _wall_seconds() -> float:
	if _wall_start_msec <= 0:
		return -1.0
	return _r1(float(Time.get_ticks_msec() - _wall_start_msec) / 1000.0)


static func _end_reason(summary: Dictionary) -> String:
	if bool(summary.get("victory", false)):
		return "victory"
	if GameManager.run_surrendered:
		return "surrender"
	if GameManager.is_game_over:
		return "lost"
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		return "host_closed"
	return "left"


static func _assist_record() -> Dictionary:
	var names: Dictionary = {1: "dmg", 2: "sup", 3: "both", 4: "team"}
	var out: Dictionary = {}
	for k in _gold_assist:
		out[names.get(int(k), "dmg")] = (_gold_assist[k] as Array).duplicate()
	return out


static func multiplayer_peer_count() -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.get_multiplayer() == null or not tree.get_multiplayer().has_multiplayer_peer():
		return 1
	return tree.get_multiplayer().get_peers().size() + 1


static func write_run(player: Node, summary: Dictionary, kind: String) -> Dictionary:
	if not _enabled():
		return {}
	var rec: Dictionary = build_record(player, summary, kind)
	append_line(JSON.stringify(rec))
	return rec


static func append_line(line: String) -> void:
	var path: String = _file_path()
	var dir: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(path):
		var f0 := FileAccess.open(path, FileAccess.READ)
		var size: int = f0.get_length() if f0 else 0
		if f0:
			f0.close()
		if size > MAX_FILE_BYTES:
			DirAccess.rename_absolute(path, path.get_basename() + "_eski.jsonl")
	var f: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()


static var last_ingest_reason: String = ""


static func ingest_remote(json_text: String, sender_peer: int) -> bool:
	last_ingest_reason = disabled_reason()
	if last_ingest_reason != "":
		last_ingest_reason = "host kaydı kapalı: " + last_ingest_reason
		return false
	if json_text.length() > MAX_RECORD_CHARS:
		last_ingest_reason = "kayıt çok büyük (%d > %d karakter)" % [json_text.length(), MAX_RECORD_CHARS]
		return false
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		last_ingest_reason = "JSON değil"
		return false
	var rec: Dictionary = parsed
	if int(rec.get("schema", 0)) != SCHEMA or str(rec.get("run_id", "")) == "":
		last_ingest_reason = "şema/run_id geçersiz (şema %d, beklenen %d)" % [int(rec.get("schema", 0)), SCHEMA]
		return false
	rec["via"] = "host"
	rec["peer"] = sender_peer
	append_line(JSON.stringify(rec))
	return true
