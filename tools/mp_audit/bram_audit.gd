extends SceneTree

## BRAM E (Buldozer) çok oyunculu denetimi (madde 1358): iki gerçek süreç (başsız LAN). İSTEMCİ = Bram (id 17, host OLMAYAN), HOST = Matthew (id 3, yaratık sahibi).
## Ölçülenler: host kuklasındaki yığın, yaratık konum farkı (host gerçek - istemci kopya), can kaybı (hasar iki kez sayılmasın), bitişte çakma.
## MP_ROLE=host|client MP_DIR MP_PORT. run_audit.ps1 -Mode bram.

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _t0: int = 0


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
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", 3):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", 17):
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
	_log("karakter kimliği: %s" % str(_gm.get("selected_char_id")))
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	for n: Node in get_nodes_in_group("enemies"):
		n.queue_free()
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var start := Vector2(974.0, 876.0)
	player.set("max_health", 1.0e5)
	player.set("health", 1.0e5)
	var drive: Dictionary = {"v": Vector2.ZERO}
	if _role == "client":
		player.global_position = start
		player.set("crit_chance_bonus", -10.0)
		player.set("input_override", _Pad.new(drive))
	else:
		player.global_position = start + Vector2(0.0, -120.0)
	await _wait(2.0)
	if _role == "host":
		var roster: Array = spawner.call("_spawnable_roster", 1)
		for i in 8:
			spawner.call("debug_spawn_creature", roster[0], 1, 1, start + Vector2(-60.0 - 20.0 * float(i / 4), -30.0 + 20.0 * float(i % 4)))
		var k: int = 0
		for e: Node in get_nodes_in_group("enemies"):
			if e.is_queued_for_deletion():
				continue
			if k < 12:
				e.call("teleport_to", start + Vector2(-70.0 - 16.0 * float(k / 4), -24.0 + 16.0 * float(k % 4)))
			else:
				e.call("teleport_to", start + Vector2(260.0 + 10.0 * float(k % 8), -300.0))
			k += 1
			e.set("speed", 0.0)
			e.set("max_health", 1.0e8)
			e.set("health", 1.0e8)
	await _wait(1.0)
	_log("yaratik=%d yer=%s" % [get_nodes_in_group("enemies").size(), str(player.global_position)])
	var t: int = Time.get_ticks_msec()
	var out: Array = []
	var did: bool = false
	var next: int = 0
	var bram: Node2D = player if _role == "client" else _rp()
	while Time.get_ticks_msec() - t < 8000:
		paused = false
		var el: float = float(Time.get_ticks_msec() - t) / 1000.0
		if _role == "client":
			player.set("health", 1.0e5)
			if el > 0.5 and not did:
				did = true
				drive["v"] = Vector2.LEFT
				player.call("_dmc_toggle_e")
				_log("E aktif=%s" % player.get("_dmc_e_active"))
			if el > 1.6:
				drive["v"] = Vector2.DOWN
			if el > 2.0:
				drive["v"] = Vector2.RIGHT
			if el > 2.6 and player.get("_dmc_e_active") == true:
				player.call("_dmc_toggle_e")
		if Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + 50
			var pile: Node = bram.get_node_or_null("DemirciBuldozer")
			var pos: Dictionary = {}
			for e: Node in get_nodes_in_group("enemies"):
				var hp: float = 1.0e8 - float(e.get("health"))
				pos[str(e.get_meta("network_enemy_id", 0))] = [snappedf(e.global_position.x, 0.1), snappedf(e.global_position.y, 0.1), hp, 1 if e.get("is_stunned") == true else 0]
			out.append({"t": Time.get_unix_time_from_system(), "p": pile.call("count") if pile else -1, "air": pile.call("airborne") if pile else -1,
				"f": int(bram.get("_dmc_bull_phase")), "b": [bram.global_position.x, bram.global_position.y], "e": pos})
		await process_frame
	var f := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	_log("BITTI")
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


## Açılış sahnesini (madde 313, HouseIntro) bitirir - madde 419 (madde 349 tuzağı): yoksa GameManager.invasion_pending true kalır,
## enemy_spawner._process (yaratık senkronu dahil) HİÇ çalışmaz ve istemci yaratıkları donuk kalır (denetim sahte sonuç verir).
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
