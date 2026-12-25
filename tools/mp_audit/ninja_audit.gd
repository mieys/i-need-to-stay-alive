extends SceneTree

## Çok oyunculu denetim: NİNJA (id 20) HOST OLMAYAN oyuncu: zehirli duman, görünmezlik, gölge, shuriken halkası host'ta görünüyor ve vuruyor mu.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode ninja


const HADIME := 14
const CLIENT_CHAR := 20

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _t0: int = 0
var _sesler: Dictionary = {}


func _ses(n: Variant) -> void:
	if not is_instance_valid(n) or n.get("stream") == null:
		return
	var p: String = (n.get("stream") as Resource).resource_path
	if p.contains("/skills/"):
		var k: String = "ses." + p.trim_prefix("res://assets/audio/skills/")
		_sesler[k] = int(_sesler.get(k, 0)) + 1


func _on_node(n: Node) -> void:
	if n is AudioStreamPlayer2D or n is AudioStreamPlayer:
		_ses.call_deferred(n)


func _initialize() -> void:
	node_added.connect(_on_node)
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _enemies() -> Array:
	return get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return not e.get("is_dead"))


func _count(script: String, host: Node) -> int:
	var n: int = 0
	for c: Node in current_scene.get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path == script and c.get("host") == host:
			n += 1
	return n


func _report(tag: String, player: Node, rp: Node) -> void:
	var a: AnimatedSprite2D = rp.get_node_or_null("AnimatedSprite2D")
	var mine: AnimatedSprite2D = player.get("anim")
	var st: Dictionary = rp.get_meta(&"ninja_fx") if rp.has_meta(&"ninja_fx") else {}
	var hp: Array = _enemies().map(func(e: Node) -> int: return int(float(e.get("max_health")) - float(e.get("health"))))
	_log("SONUC %-8s ben gizli=%s kararma=%.0f a=%.2f klip=%s duman=%d halka=%d | kukla gizli=%s a=%.2f klip=%s duman=%d halka=%d golge=%s konum=%s | kayip=%s" % [tag, player.get("is_invisible"), player.call("stealth_vision_amount"), (player as Node2D).modulate.a, mine.animation,
		_count("res://scripts/ninja_gas.gd", player), _count("res://scripts/ninja_ring.gd", player), rp.get("is_invisible"), (rp as Node2D).modulate.a, a.animation if a else "-",
		_count("res://scripts/ninja_gas.gd", rp), _count("res://scripts/ninja_ring.gd", rp), is_instance_valid(st.get("shadow")), (rp as Node2D).global_position.round(), str(hp)])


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
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set_process(false)
	var start := Vector2(974.0, 876.0)
	player.global_position = start if _role == "client" else start + Vector2(0.0, -120.0)
	FileAccess.open(_dir.path_join("ready_%s.flag" % _role), FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("ready_host.flag")) and FileAccess.file_exists(_dir.path_join("ready_client.flag")), 30.0)
	await _wait(1.0)
	var rp: Node = get_nodes_in_group("remote_players")[0]
	player.set("level", 20)
	player.set("max_health", 5000.0)
	player.set("health", 1000.0)
	player.set("item_shield_max", 9000.0)
	player.set("item_shield_hp", 3000.0)
	player.set("item_shield_regen_delay", 99.0)
	if _role == "client":
		player.set("damage_bonus", 200.0)
		player.set("facing", "right")
	if _role == "host" and spawner:
		var roster: Array = spawner.call("_spawnable_roster", 1)
		spawner.call("debug_spawn_creature", roster[0], 1, 3, start + Vector2(100, 0))
		await _wait(0.4)
		var ei: int = 0
		for e: Node in _enemies():
			e.call("teleport_to", start + Vector2(50.0 + 45.0 * ei, 20.0 - 25.0 * (ei % 2)))
			e.set("max_health", 100000.0)
			e.set("health", 100000.0)
			e.set("speed", 0.0)
			ei += 1
	await _wait(1.5)
	FileAccess.open(_dir.path_join("hazir_%s.flag" % _role), FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("hazir_host.flag")) and FileAccess.file_exists(_dir.path_join("hazir_client.flag")), 30.0)
	_t0 = Time.get_ticks_msec()
	_report("once", player, rp)
	for step: Array in [["e", "skill2", 0.5], ["e1", "", 0.9], ["edon", "skill2", 2.2], ["edon1", "", 2.7], ["r", "skill3", 3.2], ["r1", "", 4.0], ["rdon", "skill3", 5.0], ["rdon1", "", 5.8],
			["q", "skill", 6.4], ["q1", "", 7.4], ["q2", "", 11.5], ["qson", "", 15.0]]:
		await _until(func(): return Time.get_ticks_msec() - _t0 > int(float(step[2]) * 1000.0), 40.0)
		if step[1] != "":
			if _role == "client":
				Input.action_press(step[1])
				await _wait(0.08)
				Input.action_release(step[1])
		else:
			_report(step[0], player, rp)
	for k: String in _sesler:
		_log("ÖZET %s %s" % [k, _sesler[k]])
	_log("BITTI")
	await _wait(1.0)
	quit(0)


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


## Açılış sahnesini (madde 313, HouseIntro) bitirir - madde 419: yoksa GameManager.invasion_pending true kalır, yaratık senkronu çalışmaz.
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
