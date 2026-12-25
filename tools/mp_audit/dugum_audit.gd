extends SceneTree

## Çok oyunculu denetim: FELIX R "Gölge Düğümü" - Felix HOST OLMAYAN oyuncu. Beklenen: ip ve halka hostta da çıkar, içerideki yaratıklar hostta
## hapsolup merkeze çekilir, hasarı hostta alır, iş bitince iki tarafta da düğüm kalmaz.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode dugum

const HOST_CHAR := 13
const CLIENT_CHAR := 5

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _seen_at: Dictionary = {}
var _loops_seen: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _sample() -> void:
	var tag: String = "kukla" if _role == "host" else "kaster"
	var knots: int = 0
	for k in current_scene.get_children():
		if k.get_script() == null or not str(k.get_script().resource_path).ends_with("assasin_knot.gd"):
			continue
		knots += 1
		if not _count.has(tag + ".ilk"):
			_count[tag + ".ilk"] = _now()
		_count[tag + ".ip_en_cok"] = maxi(int(_count.get(tag + ".ip_en_cok", 0)), (k.get("_rope") as PackedVector2Array).size())
		var loops: Array = k.get("_loops")
		for l: Dictionary in loops:
			if l.has("gorundu"):
				if not bool(l["burst"]):
					var far: float = 0.0
					for rec: Array in (l["held"] as Dictionary).values():
						if is_instance_valid(rec[0]):
							far = maxf(far, (rec[0] as Node2D).global_position.distance_to(l["c"]))
					l["izle"][1] = snappedf(far, 0.1)
					if not l["izle"][2]:
						l["izle"][2] = snappedf(far, 0.1)
				continue
			l["gorundu"] = true
			l["izle"] = ["oto" if l["auto"] else "elle", 0.0, 0.0, (l["caught"] as Array).size(), (l["held"] as Dictionary).size(), _now(), (l["c"] as Vector2).round()]
			_loops_seen.append(l["izle"])
	_count[tag + ".halkalar [tur, son uzaklik, ilk uzaklik, yakalanan, tutulan, an, merkez]"] = str(_loops_seen)
	_count[tag + ".su_an_dugum"] = knots
	for n in current_scene.get_children():
		if n.get_script() == null or not n.get_script().resource_path.ends_with("assasin_knot.gd"):
			continue
		var rope: PackedVector2Array = n.get("_rope")
		for e in get_nodes_in_group("enemies"):
			var id: int = e.get_instance_id()
			var at: Vector2 = (e as Node2D).global_position
			if _seen_at.has(id) and rope.size() > 2 and not n.call("_is_held", e) and (_seen_at[id] as Vector2).distance_to(at) < 40.0:
				for i in range(1, rope.size() - 1):
					if Geometry2D.segment_intersects_segment(_seen_at[id], at, rope[i - 1], rope[i]) != null:
						_count[tag + ".ipten_gecen"] = int(_count.get(tag + ".ipten_gecen", 0)) + 1
						break
			_seen_at[id] = at
	var hurt: int = 0
	for e in get_nodes_in_group("enemies"):
		hurt += 1 if float(e.get("health")) < float(e.get("max_health")) - 1.0 else 0
	_count[tag + ".yarali"] = maxi(int(_count.get(tag + ".yarali", 0)), hurt)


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
	var total: float = 13.0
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
			if not did.has("kur"):
				did["kur"] = true
				player.set("max_health", 2000.0)
				player.set("health", 2000.0)
				player.set("level", 12)
				player.set("damage_bonus", 50.0)
				player.global_position = Vector2(974.0, 876.0) ## evin koruma alanı dışı (içeride Q kapalı)
				player.set("item_shield_max", 5000.0)
				player.set("item_shield_hp", 5000.0)
			player.set("health", 2000.0)
			if el > 3.5 and not did.has("bas"):
				did["bas"] = true
				Input.action_press("skill3")
				_log("R durum=%s kilit=%s kalkan=%s id=%s" % [player.get("skill3_state"), player.call("_skill_keys_blocked"), player.get("item_shield_hp"), player.call("get_skill3_id")])
			elif el > 3.7 and not did.has("birak"):
				did["birak"] = true
				Input.action_release("skill3")
				_log("R sonra=%s" % player.get("skill3_state"))
			var a: float = roundf((el - 3.5) * 1.86 / (PI / 4.0)) * PI / 4.0
			for m: Array in [["move_right", cos(a)], ["move_left", -cos(a)], ["move_down", sin(a)], ["move_up", -sin(a)]]:
				if el > 3.5 and el < 10.0 and float(m[1]) > 0.38:
					Input.action_press(m[0])
				else:
					Input.action_release(m[0])
		else:
			player.set("max_health", 100000.0)
			player.set("health", 100000.0)
			if el > 2.0 and not did.has("setup") and rp != null:
				did["setup"] = true
				player.global_position = rp.global_position + Vector2(-330.0, 0.0)
				if spawner:
					var roster: Array = spawner.call("_spawnable_roster", 1)
					for i in 24:
						spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(200, 15))
				for e in get_nodes_in_group("enemies"):
					e.set("max_health", 1.0e6)
					e.set("health", 1.0e6)
					(e as Node2D).call("teleport_to", rp.global_position + Vector2(0.0, 55.0) + Vector2.from_angle(randf() * TAU) * randf() * 45.0)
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
