extends SceneTree


const HOST_CHAR := 2
const TALON := 1
const CROP := Vector2i(640, 560)

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT"))
var _talon: bool = OS.get_environment("RE_TALON") == "1"
var _nm: Node
var _gm: Node
var _buf: Array = []
var _n: Dictionary = {"kare": 0, "el_gorunur": 0, "acik_el": 0, "hata_sirtta_el": 0, "hata_yuvada_elsiz": 0, "golge_gorunur": 0}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _sample_one(h: Node2D, icon: Node2D, shadow: Node2D, st: Dictionary) -> void:
	_n["kare"] += 1
	if shadow != null and shadow.visible:
		_n["golge_gorunur"] += 1
	if h == null:
		_n["hata_yuvada_elsiz"] += 1
		return
	if h.visible:
		if h.get_parent().get("modulate").a < 0.01:
			_n["hata_sirtta_el"] += 1
		_n["el_gorunur"] += 1
		if not icon.visible:
			_n["acik_el"] += 1
	if int(st.get("s", 0)) == 0 and h.visible:
		_n["hata_sirtta_el"] += 1
	if int(st.get("s", 0)) == 2 and icon.visible and not h.visible and not bool(h.call("_held_by_chains")):
		_n["hata_yuvada_elsiz"] += 1


func _sample(who: Node2D) -> void:
	if _role == "client":
		for w in who.get("owned_weapon_nodes"):
			if is_instance_valid(w):
				_sample_one(w.get("_spirit_hand"), w.get("icon_sprite"), w.get("shadow_sprite"), w.get("_wf_vis"))
		return
	var pv: Array = who.get("_wf_pivots")
	for i in pv.size():
		if is_instance_valid(pv[i]):
			_sample_one((pv[i] as Node).get_node_or_null("SpiritHand"), who.get("_weapon_icons")[i], who.get("_weapon_shadows")[i], who.get("_wf_vis")[i])


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HOST_CHAR):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_nm.call("start_multiplayer_game")
	else:
		await _wait(1.0)
		if not _nm.call("join_lan", "127.0.0.1", _port, "Client", TALON):
			_log("HATA join_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2, 30.0)
		_nm.call("set_local_ready", true)
	await _until(func(): return current_scene != null and current_scene.name == "Main", 60.0)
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
		player.global_position += Vector2(30.0, 60.0)
		for w in (player.get("owned_weapon_nodes") as Array).duplicate():
			if is_instance_valid(w):
				w.queue_free()
		(player.get("owned_weapon_nodes") as Array).clear()
		var owned: Array = _gm.get("owned_weapons")
		owned.clear()
		for k in ["kalkan", "tabanca", "boomerang"]:
			owned.append(load("res://scripts/enchant_defs.gd").call("new_weapon_entry", k, 1, 0))
			player.call("buy_weapon_copy", k, 1)
		player.call("_reposition_weapon_icons")
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	await _until(func(): return _role == "client" or (get_nodes_in_group("remote_players")[0].get("_weapon_icons") as Array).size() == 3, 10.0)
	var flag: String = _dir.path_join(_role + ".flag")
	FileAccess.open(flag, FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("host.flag")) and FileAccess.file_exists(_dir.path_join("client.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	var t0: int = Time.get_ticks_msec()
	var did: Dictionary = {}
	var shots: int = 0
	var total: float = 13.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - t0) / 1000.0
		if el >= total:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
		var rp: Node2D = null
		for r in get_nodes_in_group("remote_players"):
			rp = r as Node2D
		var who: Node2D = player if _role == "client" else rp
		if who == null:
			break
		if _role == "host":
			if el > 0.5 and not did.has("yer"):
				did["yer"] = true
				player.global_position = rp.global_position + Vector2(-20.0, 95.0)
				var roster: Array = spawner.call("_spawnable_roster", 1)
				for o in [Vector2(95.0, 0.0), Vector2(-95.0, 15.0)]:
					spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + o)
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				e.set("speed", 0.0)
			var foes: Array = get_nodes_in_group("enemies")
			for i in mini(2, foes.size()):
				if el < 9.4:
					foes[i].global_position = rp.global_position + [Vector2(62.0, 0.0), Vector2(-62.0, 15.0)][i]
			if el > 9.5 and not did.has("sil"):
				did["sil"] = true
				for e in get_nodes_in_group("enemies"):
					e.call("take_damage", 1.0e9)
					e.set("health", 0.0)
		elif _talon:
			if el > 3.0 and not did.has("salvo"):
				did["salvo"] = true
				player.call("_skill_talon_weapon_salvo")
			if el > 6.5 and not did.has("ayna"):
				did["ayna"] = true
				if player.get("_talon_weapon_salvo_active"):
					player.call("_end_talon_weapon_salvo")
				player.call("_skill_talon_mirror_form")
		if el >= 0.9 * shots + 1.2:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var c: Vector2 = who.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
			var rc := Rect2i(Vector2i(c) - CROP / 2 - Vector2i(0, 30), CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			_buf.append(img.get_region(rc))
			shots += 1
		else:
			await RenderingServer.frame_post_draw
		_sample(who)
	for i in _buf.size():
		(_buf[i] as Image).save_png(_dir.path_join("%s_%02d.png" % [_role, i]))
	_log("OZET %s" % JSON.stringify(_n))
	FileAccess.open(_dir.path_join(_role + "_bitti.flag"), FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("host_bitti.flag")) and FileAccess.file_exists(_dir.path_join("client_bitti.flag")), 10.0)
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
