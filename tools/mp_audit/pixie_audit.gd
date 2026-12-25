extends SceneTree

## Çok oyunculu denetim: PIXIE (id 19) HOST OLMAYAN oyuncu: Q / E / R-Q / R-E host'taki oyuncuya ve kuklalara ulaşıyor mu.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode pixie


const HADIME := 14
const CLIENT_CHAR := 19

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
	if p.contains("/skills/arashi_ken/") or p.contains("/skills/pixie/"):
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


func _fx_of(host: Node) -> String:
	var fx: Node = host.get_node_or_null("PixieFx") if host else null
	if fx == null:
		return "yok"
	return "%s kure=%.1f" % [[0, 1, 2, 3, 4].map(func(k: int) -> int: return 1 if fx.call("is_showing", k) else 0), float(fx.get("_orbs_t"))]


func _report(tag: String, player: Node, rp: Node) -> void:
	var a: AnimatedSprite2D = rp.get_node_or_null("AnimatedSprite2D")
	_log("SONUC %-8s hiz=%.1f aralik=%.4f isabet=%.2f hasar=%.3f can=%.1f kalkan=%.1f guc=%.2f kendi_fx=%s kukla_fx=%s kukla_klip=%s kalan=%s | azami_can=%.0f boy=%.2f kukla_boy=%.2f kukla_azami=%.0f form_fx=%d kukla_form_fx=%d" % [tag, player.call("get_effective_move_speed"), player.call("get_attack_interval_mult"),
		player.get("pixie_hit_bonus"), player.get("pixie_damage_bonus"), player.get("health"), player.get("item_shield_hp"), player.get("damage_bonus"), _fx_of(player), _fx_of(rp), a.animation if a else "-", player.get("_pixie_left"),
		player.get("max_health"), player.get("pixie_size"), rp.get("pixie_size"), rp.get("max_health"), 1 if player.has_node("PixieFormFx") else 0, 1 if rp.has_node("PixieFormFx") else 0])
	_log("KAZANC %-8s %s | alinan %s" % [tag, str(load("res://scripts/balance_log.gd").get("_gain")), str(load("res://scripts/balance_log.gd").get("_taken"))])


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
	await _wait(0.5)
	FileAccess.open(_dir.path_join("hazir_%s.flag" % _role), FileAccess.WRITE).close()
	await _until(func(): return FileAccess.file_exists(_dir.path_join("hazir_host.flag")) and FileAccess.file_exists(_dir.path_join("hazir_client.flag")), 30.0)
	_t0 = Time.get_ticks_msec()
	_report("once", player, rp)
	for step: Array in [["q", "skill", 1.0], ["q", "", 2.2], ["e", "skill2", 2.5], ["e", "", 3.6], ["dilek", "skill3", 4.0], ["dilek", "", 5.0], ["guc", "skill", 5.2], ["guc", "", 7.0],
			["bitti", "", 18.5], ["sifir", "", 18.6], ["dilek2", "skill3", 19.0], ["sifa", "skill2", 19.6], ["sifa1", "", 21.0], ["sifa2", "", 25.0], ["son", "", 33.5],
			["sifir", "", 33.6], ["dilek3", "skill3", 34.0], ["form", "skill3", 34.4], ["form1", "", 36.5], ["form2", "", 47.0], ["bitti2", "", 51.0]]:
		await _until(func(): return Time.get_ticks_msec() - _t0 > int(float(step[2]) * 1000.0), 40.0)
		if step[1] != "":
			if _role == "client":
				Input.action_press(step[1])
				await _wait(0.08)
				Input.action_release(step[1])
		elif step[0] == "sifir":
			if _role == "client":
				player.set("skill3_state", "ready")
				player.set("skill3_timer", 0.0)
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
