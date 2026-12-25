extends SceneTree
const PROJ_SCRIPT := "res://scripts/boomerang_projectile.gd"
const HADIME := 14
const CLIENT_CHAR := 2

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _copy_bounces: Dictionary = {}
var _mills_seen: Dictionary = {}
var _beh: Node = null
var _cuts: Dictionary = {}
var _spots: Dictionary = {}
var _ends: Dictionary = {}
var _seen_up: Dictionary = {}
var _slot_ready: bool = false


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
	var hop: GDScript = load("res://scripts/launch_hop.gd")
	for e in get_nodes_in_group("enemies"):
		var id: int = int(e.get_meta("network_enemy_id", 0))
		if not _spots.has(id) and not _slot_ready:
			continue
		if hop.call("airborne", e):
			_seen_up[id] = true
			_count["en_yuksek"] = maxi(int(_count.get("en_yuksek", 0)), int(float(hop.call("height_of", e)) * 10.0))
		if not _spots.has(id):
			_spots[id] = (e as Node2D).global_position
		_ends[id] = (e as Node2D).global_position
	_count["havalanan"] = _seen_up.size()
	var moved: float = 0.0
	for id in _ends:
		moved = maxf(moved, (_ends[id] as Vector2).distance_to(_spots[id]))
	_count["en_cok_itilen"] = int(moved)
	for icon in current_scene.find_children("MincikaRig*", "", true, false):
		if icon.call("attacking"):
			var own: bool = current_scene.get_node("Player").is_ancestor_of(icon)
			_count["vurus_karesi_%s" % ("kendi" if own else "kukla")] = int(_count.get("vurus_karesi_%s" % ("kendi" if own else "kukla"), 0)) + 1
	if _role == "host":
		var hurt: int = 0
		for e in get_nodes_in_group("enemies"):
			if float(e.get("health")) < float(e.get("max_health")) - 1.0:
				hurt += 1
		_count["hasar_alan"] = maxi(hurt, int(_count.get("hasar_alan", 0)))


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
		var entry: Dictionary = load("res://scripts/enchant_defs.gd").call("new_weapon_entry", "mincika", 1, 0)
		entry["enchant"] = {"id": "ayaklari_yerden", "ups": [], "final": false}
		owned.append(entry)
		player.call("buy_weapon_copy", "mincika", 1)
		for w in player.get("owned_weapon_nodes"):
			if is_instance_valid(w) and is_instance_valid(w.get("enchant_behavior")):
				_beh = w.get("enchant_behavior")
		_log("davranış %s" % (_script_path(_beh) if _beh else "YOK"))
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	var start := Vector2(974.0, 876.0)
	player.global_position = start if _role == "client" else start + Vector2(0.0, -120.0)
	await _wait(1.0)
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 11.0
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
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 6, rp.global_position + Vector2(110, 0)))
				_events.append([el, "ev.yaratik", n])
			var ei: int = 0
			for e in get_nodes_in_group("enemies"):
				e.call("teleport_to", start + Vector2(80.0 + 28.0 * float(ei % 3) - 25.0, -28.0 + 40.0 * float(ei / 3)))
				ei += 1
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				e.set("speed", 0.0)
		if _role == "client" and el > 6.0 and not did.has("teshis"):
			did["teshis"] = true
			var near: float = INF
			var can: int = 0
			var wp: Node = (player.get("owned_weapon_nodes") as Array)[0] if not (player.get("owned_weapon_nodes") as Array).is_empty() else null
			for e in get_nodes_in_group("enemies"):
				near = minf(near, (e as Node2D).global_position.distance_to(player.global_position))
				if wp != null and bool(wp.call("_can_target", e)):
					can += 1
			_log("TEŞHİS yaratık %d en yakın %.0f hedeflenebilir %d silah %s menzil %s görünür %s istila %s içeride %s konum %s" % [get_nodes_in_group("enemies").size(), near, can,
				wp, wp.get("attack_range") if wp else "-", player.visible, _gm.get("invasion_pending"), _gm.get("is_in_house"), player.global_position])
		_slot_ready = el > 3.0
		if _slot_ready:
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
