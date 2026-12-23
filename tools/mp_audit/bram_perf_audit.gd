extends SceneTree

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _who: String = OS.get_environment("MP_WHO") if OS.get_environment("MP_WHO") != "" else "client"
var _n: int = int(OS.get_environment("MP_N")) if OS.get_environment("MP_N") != "" else 200
var _nm: Node
var _gm: Node


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _rp() -> Node2D:
	for r in get_nodes_in_group("remote_players"):
		return r as Node2D
	return null


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	var mine: int = 17 if _role == _who else 3
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", mine):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", mine):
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
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var start := Vector2(974.0, 876.0)
	player.set("max_health", 1.0e7)
	player.set("health", 1.0e7)
	var bramming: bool = _role == _who
	var drive: Dictionary = {"v": Vector2.ZERO}
	if bramming:
		player.global_position = start
		player.set("crit_chance_bonus", -10.0)
		player.set("input_override", _Pad.new(drive))
	else:
		player.global_position = start + Vector2(0.0, -150.0)
	await _wait(2.0)
	if _role == "host":
		var roster: Array = spawner.call("_spawnable_roster", 1)
		for i in _n:
			spawner.call("debug_spawn_creature", roster[0], 1, 1, start)
		var k: int = 0
		for e: Node in get_nodes_in_group("enemies"):
			if e.is_queued_for_deletion():
				continue
			e.call("teleport_to", start + Vector2(-50.0 - 9.0 * float(k % 20), -70.0 + 14.0 * float(k / 20)))
			e.set("speed", 25.0)
			e.set("max_health", 1.0e8)
			e.set("health", 1.0e8)
			k += 1
	await _wait(2.0)
	Engine.max_fps = 0
	_log("yaratik=%d" % get_nodes_in_group("enemies").size())
	var t: int = Time.get_ticks_msec()
	var did: bool = false
	var last: int = Time.get_ticks_usec()
	var frames: Dictionary = {"once": [], "e": [], "sonra": []}
	var peak: Dictionary = {"yigin": 0, "hava": 0, "dugum": 0}
	var bram: Node2D = player if bramming else _rp()
	var host_conn: ENetConnection = null
	if root.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		host_conn = (root.multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	var bytes: Dictionary = {"once": 0.0, "e": 0.0, "sonra": 0.0}
	if host_conn:
		host_conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	while Time.get_ticks_msec() - t < 11000:
		paused = false
		player.set("health", 1.0e7)
		var el: float = float(Time.get_ticks_msec() - t) / 1000.0
		if bramming:
			if el > 3.0 and not did:
				did = true
				drive["v"] = Vector2.LEFT
				player.call("_dmc_toggle_e")
			if el > 4.2:
				drive["v"] = Vector2.DOWN
			if el > 4.9:
				drive["v"] = Vector2.RIGHT
			if el > 5.6:
				drive["v"] = Vector2.UP
			if el > 6.4:
				drive["v"] = Vector2.LEFT
		var phase: String = "once" if el < 3.0 else ("e" if el < 8.0 else "sonra")
		await process_frame
		var now: int = Time.get_ticks_usec()
		(frames[phase] as Array).append(float(now - last) / 1000.0)
		if now - last > 40000:
			var pl: Node = bram.get_node_or_null("DemirciBuldozer")
			_log("BUYUK %.0f ms el=%.2f hava=%d dugum=%d " % [float(now - last) / 1000.0, el, int(pl.call("airborne")) if pl else 0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
		last = now
		var pile: Node = bram.get_node_or_null("DemirciBuldozer")
		if pile:
			peak["yigin"] = maxi(peak["yigin"], int(pile.call("count")))
			peak["hava"] = maxi(peak["hava"], int(pile.call("airborne")))
		peak["dugum"] = maxi(peak["dugum"], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		if host_conn:
			bytes[phase] += host_conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	for ph: String in ["once", "e", "sonra"]:
		var a: Array = frames[ph]
		if a.is_empty():
			continue
		var sum: float = 0.0
		for v: float in a:
			sum += v
		a.sort()
		_log("%-5s kare=%d ort=%.2f ms  p95=%.2f  p99=%.2f  maks=%.1f  gonderilen=%.0f KB" % [ph, a.size(), sum / a.size(),
			a[int(a.size() * 0.95)], a[int(a.size() * 0.99)], a[a.size() - 1], float(bytes[ph]) / 1024.0])
	_log("Bram=%s tepe: %s" % [_who, str(peak)])
	await _wait(1.0)
	quit()


class _Pad extends RefCounted:
	var d: Dictionary

	func _init(x: Dictionary) -> void:
		d = x

	func move_vector() -> Vector2:
		return d["v"]

	func just_pressed(_a: StringName) -> bool:
		return false

	func held(_a: StringName) -> bool:
		return false

	func spirit_id() -> String:
		return ""

	func pet_kind() -> String:
		return ""


func _until(cond: Callable, timeout: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		paused = false
		await process_frame


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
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
