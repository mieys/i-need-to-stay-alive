extends SceneTree

## Çok oyunculu denetim: HÜCUM ÇAĞRISI ruhani büyüsü (madde 1453) - basan HOST OLMAYAN oyuncu (ruhani = hucum), host'un ruhanisi Adc.
## İki tarafta kendi hızı / atış aralığı, kendi ve kukla üstündeki efekt sayısı, dalganın yalnız basanda olduğu ölçülür.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode hucum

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


func _fx_of(host: Node) -> String:
	var out: Array = []
	for c in host.get_children():
		if c.is_in_group(&"fx_spirit_hucum") and not c.is_queued_for_deletion():
			out.append("dalga" if c.get("caller") else "duz")
	return str(out)


func _report(tag: String, player: Node, rp: Node) -> void:
	_log("SONUC %-6s hiz=%.2f aralik=%.4f kendi_fx=%s kukla_fx=%s ruhani=%s rozet=%s" % [tag, player.call("get_effective_move_speed"), player.call("get_attack_interval_mult"),
		_fx_of(player), _fx_of(rp) if rp else "YOK", player.get("spirit_state"), (player.call("get_status_effects") as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "hucum")])


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	_gm.set("selected_spiritual", "hucum" if _role == "client" else "adc")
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
	_gm.set("selected_spiritual", "hucum" if _role == "client" else "adc")
	_report("once", player, rp)
	if _role == "client":
		player.call("_try_spirit_skill")
	else:
		await _until(func(): return float(player.get("_hucum_timer")) > 0.0, 10.0)
	await _wait(1.0)
	_report("1sn", player, rp)
	await _wait(8.0)
	_report("9sn", player, rp)
	await _wait(2.5)
	_report("11sn", player, rp)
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
