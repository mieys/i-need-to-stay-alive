extends SceneTree

## Çok oyunculu denetim: Damian R Kan Sürüsü - Damian HOST OLMAYAN oyuncu. İki tarafta r_* efektleri, sürü boyu, kan / bitiş / final bilgisi.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode damianr

const HOST_CHAR := 2
const CLIENT_CHAR := 13
const VAMPIR_FX := "res://scripts/vampir_fx.gd"
const BODY_CENTER := Vector2(0, -6)

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _t0: int = 0
var _seen: Dictionary = {}   ## düğüm kimliği -> true
var _first: Dictionary = {}  ## tür -> ilk görülme sn
var _info: Dictionary = {}   ## tür -> {layers, ground_z, front_z, max_off, frames}


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _vis(n: Node2D) -> Vector2:
	return (load("res://scripts/physics_interp.gd") as GDScript).call("visual_position", n)


func _note(key: String) -> void:
	if not _first.has(key):
		_first[key] = _now()
	_info[key] = int(_info.get(key, 0)) + 1


func _sample(player: Node2D) -> void:
	for c in current_scene.get_children():
		var sc: Script = c.get_script()
		if sc == null or sc.resource_path != "res://scripts/vampir_ulti_fx.gd" or _seen.has(c.get_instance_id()):
			continue
		_seen[c.get_instance_id()] = true
		_note(str(c.get("kind")))
	var body: Node2D = player
	if _role == "host":
		var rps: Array = get_nodes_in_group("remote_players")
		body = rps[0] if rps.size() > 0 else null
	if body == null:
		return
	var a: String = str((body.get("anim") as AnimatedSprite2D).animation)
	if a.begins_with("pickup_"):
		_note("durus")
	var sw: Variant = body.get("_vampir_swarm")
	if not is_instance_valid(sw):
		if _first.has("suru") and not _first.has("suru_bitti"):
			_first["suru_bitti"] = _now()
		return
	_note("suru")
	_info["en_cok"] = maxi(int(_info.get("en_cok", 0)), int(sw._pos.size()))
	if sw._blood.has(true):
		_note("kan")
	if sw.ending:
		_note("bitis_uyarisi")
	if sw.is_finale():
		_note("final")
	if sw._halo.size() == 8 and sw._halo[0].texture != null:
		_note("hale")


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	_gm.set("debug_immortal", true)
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HOST_CHAR):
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
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	_log("karakter %s" % str(_gm.get("selected_char_id")))
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 14.0
	var last: int = Time.get_ticks_msec()
	while true:
		paused = false
		var now: int = Time.get_ticks_msec()
		var dt: float = float(now - last) / 1000.0
		last = now
		var el: float = float(now - _t0) / 1000.0
		if el >= total:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		if _role == "host" and not did.has("dusman") and el > 2.6:
			did["dusman"] = true
			var rps: Array = get_nodes_in_group("remote_players")
			var at: Vector2 = (rps[0] as Node2D).global_position if rps.size() > 0 else player.global_position
			for i in 40:
				spawner.call("debug_spawn_creature", spawner.call("_spawnable_roster", 1)[0], 1, 1, at + Vector2(cos(i * 0.7), sin(i * 0.7)) * (70.0 + 3.0 * i))
		if _role == "client":
			if not did.has("yer"):
				did["yer"] = true
				player.global_position = Vector2(1620, 610)
				player.reset_physics_interpolation()
			if el > 3.0 and not did.has("in"):
				did["in"] = true
				player.set("level", 12)
				player.set("damage_bonus", 60.0)
				player.set("skill3_state", "ready")
				player.set("skill3_timer", 0.0)
				player.call("_activate_skill3")
				_log("R basıldı %.2f aktif=%s" % [el, str(player.get("_vampir_bats_active"))])
			if el > 9.0 and not did.has("son"):
				did["son"] = true
				player.set("skill3_timer", 1.2)
		_sample(player)
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "first": _first, "info": _info}))
	out.close()
	_log("ilk: %s" % JSON.stringify(_first))
	_log("bilgi: %s" % JSON.stringify(_info))
	_log("bitti")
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


## Açılış sahnesini bitirir (madde 419 / 349 tuzağı; evcil_audit.gd ile aynı).
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	root.get_node("GameManager").set("invasion_pending", false)
