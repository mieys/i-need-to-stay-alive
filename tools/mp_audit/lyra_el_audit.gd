extends SceneTree

## Çok oyunculu denetim: LYRA el büyüleri (Arcane Lanet, Hortum, Don Nova) - kaster HOST OLMAYAN oyuncu.
## Beklenen: host kuklası lanet_ / hortum_ / donnova_ kliplerini oynatır, elde aynı büyü görünür (kaster ile aynı süre), 3 hortum kuklanın
## avuçlarından (sol, sağ, sol) çıkar, sonra iki tarafta aynı yerde dolaşır; el efektleri geride kalmaz.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode lyra_el

const HADIME := 14
const CLIENT_CHAR := 4

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}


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
	var anim: AnimatedSprite2D = who.get("anim")
	var clip: String = str(anim.animation)
	for pre: String in ["lanet_", "hortum_", "donnova_"]:
		if clip.begins_with(pre):
			_count["%s.%s" % [tag, clip]] = snappedf(float(_count.get("%s.%s" % [tag, clip], 0.0)) + root.get_process_delta_time(), 0.001)
	var left: int = 0
	for c in who.get_children():
		var f: String = str(c.scene_file_path).get_file().get_basename()
		if f.begins_with("fx_buyucu_el_"):
			left += 1
			var shown: bool = false
			for s in c.get_node("Hands").get_children():
				shown = shown or (s as Sprite2D).visible
			if shown:
				_count["%s.%s" % [tag, f]] = snappedf(float(_count.get("%s.%s" % [tag, f], 0.0)) + root.get_process_delta_time(), 0.001)
	_count[tag + ".el_fx_kaldi"] = left
	var live: int = 0
	for c in current_scene.get_children():
		if str(c.scene_file_path).ends_with("fx_buyucu_tornado.tscn"):
			live += 1
			if not c.has_meta("sayildi"):
				c.set_meta("sayildi", true)
				var side: String = "sol" if (c as Node2D).global_position.x < who.global_position.x else "sag"
				_count[tag + ".hortum_eli"] = str(_count.get(tag + ".hortum_eli", "")) + side + ("(elden) " if c.call("is_launching") else "(DOGRUDAN) ")
		elif c is Node2D and str(c.get_script().resource_path if c.get_script() else "").ends_with("fx_arcane_skull_bounce.gd") and not c.has_meta("sayildi"):
			c.set_meta("sayildi", true)
			if int(c.get("hop")) == 0:
				_count[tag + ".goz_cikisi"] = str(((c.get("from_pos") as Vector2) - who.global_position).round())
		elif str(c.scene_file_path).ends_with("fx_frost_nova_burst.tscn") and not c.has_meta("sayildi"):
			c.set_meta("sayildi", true)
			_count[tag + ".nova_dalgasi"] = int(_count.get(tag + ".nova_dalgasi", 0)) + 1
	_count[tag + ".hortum_canli"] = live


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
	var total: float = 12.0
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
			player.set("_buyucu_variation_cooldowns", [0.0, 0.0, 0.0, 0.0] as Array[float])
			if el > 2.2 and not did.has("lanet"):
				did["lanet"] = true
				player.set("buyucu_variation_set", 0)
				player.call("_buyucu_try_activate_variation")
			if el > 4.5 and not did.has("buz"):
				did["buz"] = true
				player.call("_buyucu_try_activate_variation_r")
			if el > 7.5 and not did.has("hortum"):
				did["hortum"] = true
				player.set("facing", "down")
				player.set("buyucu_variation_set", 1)
				player.call("_buyucu_try_activate_variation")
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-160.0, 0.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(150, 15)))
				_events.append([el, "ev.yaratik", n])
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				(e as Node2D).call("teleport_to", rp.global_position + Vector2(150.0, 15.0))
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
