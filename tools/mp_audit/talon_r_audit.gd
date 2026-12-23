extends SceneTree

const HADIME := 14
const CLIENT_CHAR := 1
const WEAPONS := ["uzunkilic", "tabanca", "yay"]
const EVOS := ["talon_r1", "talon_r2", "talon_rf"]

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _shatter_seen: Dictionary = {}
var _prev_ang: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _script_path(n: Node) -> String:
	var s: Script = n.get_script() as Script
	return s.resource_path if s != null else ""


func _sample() -> void:
	for n in current_scene.get_children():
		if _script_path(n) == "res://scripts/fx_talon_shatter.gd" and not _shatter_seen.has(n.get_instance_id()):
			_shatter_seen[n.get_instance_id()] = true
			_count["kirilma.kopya"] = (n.get("_shards") as Array).size()
			_count["kirilma.gorselli"] = (n.get("_sprites") as Array).filter(func(x): return x.texture != null).size()
		if _script_path(n) == "res://scripts/fx_talon_shatter.gd":
			_count["patlama"] = maxi(int(_count.get("patlama", 0)), (n.get("_booms") as Array).size())
	_count["kirilma"] = _shatter_seen.size()
	if _role != "host":
		return
	for rp in get_nodes_in_group("remote_players"):
		if rp.get("_talon_formation") != "salvo" or int(rp.get("_talon_copies")) != 3:
			continue
		var icons: Array = rp.get("_weapon_icons")
		if icons.size() != 6:
			continue
		var glass: Array = icons.map(func(ic): return ic.material is ShaderMaterial and (ic.material as ShaderMaterial).shader.resource_path.ends_with("talon_form_weapon.gdshader"))
		_count["kukla.cam_kopya"] = glass.slice(3).count(true)
		_count["kukla.cam_asil"] = glass.slice(0, 3).count(true)
		var ang: Array = icons.map(func(ic): return (ic.position as Vector2).angle())
		if _prev_ang.size() == 6:
			var din: float = angle_difference(_prev_ang[0], ang[0])
			var dout: float = angle_difference(_prev_ang[3], ang[3])
			if absf(din) > 0.001 and din * dout < 0.0:
				_count["kukla.ters_donus"] = int(_count.get("kukla.ters_donus", 0)) + 1
			elif absf(din) > 0.001:
				_count["kukla.ayni_yon"] = int(_count.get("kukla.ayni_yon", 0)) + 1
		_prev_ang = ang
		_count["kukla.ic_yaricap"] = roundi((icons[0].position as Vector2).length())
		_count["kukla.dis_yaricap"] = roundi((icons[3].position as Vector2).length())


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HADIME):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", CLIENT_CHAR):
			_log("HATA join_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2, 30.0)
		_nm.call("set_local_ready", true)
	await _until(func(): return current_scene != null and current_scene.name == "Main", 60.0)
	if current_scene == null or current_scene.name != "Main":
		_log("HATA Main yok"); quit(1); return
	await _wait(2.0)
	var ws: Node = _find_by_method(current_scene, "_auto_pick_random_card")
	if ws:
		ws.call("_auto_pick_random_card")
	await _wait(1.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	_finish_house_intro()
	await _wait(1.5)
	var player: Node2D = current_scene.get_node_or_null("Player") as Node2D
	if player == null:
		_log("HATA Player yok"); quit(1); return
	if _role == "client":
		for w in (player.get("owned_weapon_nodes") as Array).duplicate():
			if is_instance_valid(w):
				w.queue_free()
		(player.get("owned_weapon_nodes") as Array).clear()
		var owned: Array = _gm.get("owned_weapons")
		owned.clear()
		for k in WEAPONS:
			owned.append(load("res://scripts/enchant_defs.gd").call("new_weapon_entry", k, 1, 0))
			player.call("buy_weapon_copy", k, 1)
		for id in EVOS:
			player.call("apply_skill_evolution", id, true)
		_log("silah %d" % (player.get("owned_weapon_nodes") as Array).size())
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 14.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= total:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		var rp: Node2D = null
		for r in get_nodes_in_group("remote_players"):
			rp = r as Node2D
		if _role == "client":
			player.set("item_shield_max", 4000.0)
			player.set("item_shield_hp", 4000.0)
			player.set("max_health", 100000.0)
			player.set("health", 100000.0)
			if el > 3.0 and not did.has("r"):
				did["r"] = true
				player.set("skill3_state", "ready")
				player.call("_activate_skill3")
				_count["r.basildi"] = 1 if player.get("_talon_mirror_form_active") else 0
			if el > 4.0 and not did.has("q"):
				did["q"] = true
				player.set("skill_state", "ready")
				player.call("_activate_skill")
				_count["q.basildi"] = 1 if player.get("_talon_weapon_salvo_active") else 0
			if did.has("q") and el > 8.0 and not did.has("son"):
				did["son"] = true
				_count["form.kalan_ms"] = int(float(player.get("skill3_timer")) * 1000.0)
				player.set("skill3_timer", 0.01)
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-60.0, 0.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 6, rp.global_position + Vector2(110, 0)))
				_events.append([el, "ev.yaratik", n])
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				e.set("speed", 0.0)
		_sample()
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "events": _events, "count": _count}))
	out.close()
	var keys: Array = _count.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET sayı %-28s %d" % [str(k), int(_count[k])])
	_log("bitti: %d olay" % _events.size())
	await _wait(2.0)
	quit()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _until(cond: Callable, timeout: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		paused = false
		await process_frame


func _find_by_method(n: Node, method: String) -> Node:
	if n.has_method(method):
		return n
	for c in n.get_children():
		var r: Node = _find_by_method(c, method)
		if r:
			return r
	return null


func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	root.get_node("GameManager").set("invasion_pending", false)
