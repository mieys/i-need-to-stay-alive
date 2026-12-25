extends SceneTree

## Çok oyunculu denetim: ZAMAN KIRILMASI ruhani büyüsü - basan HOST OLMAYAN oyuncu (ruhani = zaman), host'un ruhanisi Adc.
## İki tarafta yaratık saati (1.0 / 0.2), saatin kimin altında olduğu ve uzaktaki yaratıkların 1 saniyede yürüdüğü yol ölçülür.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode zaman

const HADIME := 14
const CLIENT_CHAR := 2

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


func _fx_of(host: Node) -> int:
	return host.get_children().filter(func(c: Node) -> bool: return c.is_in_group(&"fx_spirit_zaman") and not c.is_queued_for_deletion()).size()


func _report(tag: String, player: Node, rp: Node) -> void:
	var from: Dictionary = {}
	for e: Node in get_nodes_in_group("enemies"):
		if e.get("is_dead") != true:
			from[e] = (e as Node2D).global_position
	await _wait(1.0)
	var sum: float = 0.0
	var n: int = 0
	for e: Variant in from:
		if is_instance_valid(e):
			sum += (e as Node2D).global_position.distance_to(from[e])
			n += 1
	_log("SONUC %-6s olcek=%.2f yol=%.1f yaratik=%d kendi_fx=%d kukla_fx=%d ruhani=%s" % [tag, load("res://scripts/enemy_time.gd").scale, sum / maxf(n, 1.0), n,
		_fx_of(player), _fx_of(rp) if rp else -1, player.get("spirit_state")])


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	_gm.set("selected_spiritual", "zaman" if _role == "client" else "adc")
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
		spawner.set("_spawn_timer", 1.0e9)
	var start := Vector2(974.0, 876.0)
	player.global_position = start if _role == "client" else start + Vector2(0.0, -120.0)
	FileAccess.open(_dir.path_join("ready_%s.flag" % _role), FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("ready_host.flag")) and FileAccess.file_exists(_dir.path_join("ready_client.flag")), 30.0)
	await _wait(1.0)
	var rp: Node = get_nodes_in_group("remote_players")[0]
	_gm.set("selected_spiritual", "zaman" if _role == "client" else "adc")
	if _role == "host":
		spawner.set("_spawn_timer", 1.0e9)
		var roster: Array = spawner.call("_spawnable_roster", 1)
		_log("dogdu=%d" % int(spawner.call("debug_spawn_creature", roster[0], 1, 12, player.global_position + Vector2(420.0, 120.0))))
		player.set("debug_no_fire", true)
	_gm.set("debug_immortal", true)
	await _wait(1.0)
	await _report("once", player, rp)
	if _role == "client":
		await _wait(2.0)
		player.call("_try_spirit_skill")
	else:
		await _until(func(): return float(load("res://scripts/enemy_time.gd").scale) < 0.9, 15.0)
	await _wait(1.5)
	await _report("2sn", player, rp)
	await _wait(1.0)
	await _report("4sn", player, rp)
	await _wait(4.5)
	await _report("10sn", player, rp)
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
