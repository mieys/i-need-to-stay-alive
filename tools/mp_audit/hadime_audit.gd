extends SceneTree

## Çok oyunculu denetim: HADİME E kara büyü ritüeli - kaster HOST OLMAYAN oyuncu.
## Beklenen: host kuklası ritual_ klibini oynatır, küre + leke kuklada da doğar, çukur iki tarafta AYNI yerde ve lekeden SONRA açılır.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode hadime

const HOST_CHAR := 13
const CLIENT_CHAR := 14

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _p0: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _sample() -> void:
	var who: Node2D = current_scene.get_node_or_null("Player") as Node2D
	var tag: String = "kaster"
	if _role == "host":
		tag = "kukla"
		who = null
		for r in get_nodes_in_group("remote_players"):
			who = r as Node2D
	if who == null:
		return
	var clip: String = str((who.get("anim") as AnimatedSprite2D).animation)
	var now: int = Time.get_ticks_msec()
	if clip.begins_with("ritual_"):
		if not _count.has(tag + ".klip"):
			_count[tag + ".klip"] = clip
			_count["_bas"] = now
			_p0 = who.global_position
		_count[tag + ".klip_sn"] = float(now - int(_count["_bas"])) / 1000.0
		_count[tag + ".kaydi"] = maxf(float(_count.get(tag + ".kaydi", 0.0)), who.global_position.distance_to(_p0))
	_count[tag + ".son_klip"] = clip
	var fx: Node = who.get_node_or_null("FxHadimeRitual")
	if fx != null:
		_count[tag + ".kure_yon"] = fx.get("face")
		_count[tag + ".kure_hedef"] = (fx.get("pit_pos") as Vector2).round()
	_count[tag + ".kure_kaldi"] = fx != null
	for b: Node in get_nodes_in_group("hadime_ritual_blots"):
		if not _count.has(tag + ".leke_sn"):
			_count[tag + ".leke_sn"] = float(now - int(_count.get("_bas", now))) / 1000.0
		_count[tag + ".leke_yer"] = (b as Node2D).global_position.round()
		for h: Node in get_nodes_in_group("hadime_black_holes"):
			_count[tag + ".leke_cukurun_altinda"] = b.get_index() < h.get_index()
	_count[tag + ".leke_kaldi"] = not get_nodes_in_group("hadime_ritual_blots").is_empty()
	for h: Node in get_nodes_in_group("hadime_black_holes"):
		if not _count.has(tag + ".cukur_sn"):
			_count[tag + ".cukur_sn"] = float(now - int(_count.get("_bas", now))) / 1000.0
			_count[tag + ".cukur_yer"] = (h as Node2D).global_position.round()
	_count[tag + ".cukur_adet"] = maxi(int(_count.get(tag + ".cukur_adet", 0)), get_nodes_in_group("hadime_black_holes").size())


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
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
	for w in (player.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 9.0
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
			player.set("level", 12)
			if el > 2.2 and not did.has("bas"):
				did["bas"] = true
				Input.action_press("skill2")
				Input.action_press("move_left")
			if el > 3.0 and not did.has("birak"):
				did["birak"] = true
				Input.action_release("skill2")
				Input.action_release("move_left")
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-160.0, 0.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(230, 15)))
				_events.append([el, "ev.yaratik", n])
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				(e as Node2D).call("teleport_to", rp.global_position + Vector2(230.0, 15.0))
		_sample()
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(str(_count))
	out.close()
	var keys: Array = _count.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET %-20s %s" % [str(k), str(_count[k])])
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


## Açılış sahnesini (madde 313, HouseIntro) bitirir - madde 419: yoksa GameManager.invasion_pending true kalır, yaratık senkronu çalışmaz.
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
