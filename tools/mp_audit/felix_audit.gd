extends SceneTree

## Çok oyunculu denetim: FELIX E hamle duruşu + pasif Gölge İkizi - Felix HOST OLMAYAN oyuncu.
## Beklenen: host kuklası dash_ klibini oynatır, can düşünce kukla görünmez olur, kopya hostta da doğup yürür, hostun kopyaya verdiği hasar sahibine gider,
## kopya ölünce bıçaklar hostta da doğar, yaratıklar hostta hasar alır ve korkar.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode felix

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
	if clip.begins_with("dash_"):
		_count[tag + ".durus"] = clip
	for ch in who.get_children():
		if ch.scene_file_path.ends_with("fx_assasin_dash.tscn") and ch.get("_vp") != null:
			_count[tag + ".kuyruk_boy"] = roundf(float(ch.get("_len")))
			_count[tag + ".kuyruk_bas"] = maxf(float(_count.get(tag + ".kuyruk_bas", 0.0)), roundf(float(ch.call("_head"))))
			if ch.get("_arrived") == true and not _count.has(tag + ".kuyruk_varis"):
				_count[tag + ".kuyruk_varis"] = snappedf(float(ch.get("_age")), 0.01)
	for n in current_scene.get_children():
		if n is CPUParticles2D and (n as CPUParticles2D).amount == 28:
			_count[tag + ".eski_patlama"] = int(_count.get(tag + ".eski_patlama", 0)) + 1
	var inv: bool = bool(who.call("is_invisible_now")) if _role == "client" else who.get("is_invisible") == true
	if inv:
		if not _count.has(tag + ".gorunmez_bas"):
			_count[tag + ".gorunmez_bas"] = _now()
			_count[tag + ".gorunmez_alfa"] = snappedf(who.modulate.a, 0.01)
		_count[tag + ".gorunmez_son"] = _now()
	if _now() > 8.8:
		if inv:
			if not _count.has(tag + ".q_gorunmez_bas"):
				_count[tag + ".q_gorunmez_bas"] = _now()
			_count[tag + ".q_gorunmez_son"] = _now()
		for n in current_scene.get_children():
			if n.scene_file_path.ends_with("fx_assasin_shadow_hit.tscn") and not n.has_meta("sayildi"):
				n.set_meta("sayildi", true)
				_count[tag + ".q_kesik_fx"] = int(_count.get(tag + ".q_kesik_fx", 0)) + 1
		var echo: Node = who.get_node_or_null("AssasinPassiveFx")
		if echo != null and float(echo.call("time_left")) > 0.0:
			_count[tag + ".yanki_son"] = _now()
	_count[tag + ".son_alfa"] = snappedf(who.modulate.a, 0.01)
	var ds: Array = get_nodes_in_group("player_decoys")
	for d: Node2D in ds:
		if not _count.has(tag + ".kopya_bas"):
			_count[tag + ".kopya_bas"] = _now()
			_p0 = d.global_position
		_count[tag + ".kopya_yol"] = maxf(float(_count.get(tag + ".kopya_yol", 0.0)), roundf(d.global_position.distance_to(_p0)))
		_count[tag + ".kopya_can"] = snappedf(float(d.get("health")) / float(d.get("max_health")), 0.01)
		_count[tag + ".kopya_yer"] = d.global_position.round()
		_count[tag + ".kopya_klip"] = str((d.get("sprite") as AnimatedSprite2D).animation)
	_count[tag + ".kopya_kaldi"] = ds.size()
	for n in current_scene.get_children():
		if n.get("kind") == "assasin_blades":
			_count[tag + ".bicak"] = (n as Node2D).global_position.round()
	var feared: int = 0
	var hurt: int = 0
	for e in get_nodes_in_group("enemies"):
		feared += 1 if e.get("is_feared") == true else 0
		hurt += 1 if float(e.get("health")) < float(e.get("max_health")) - 1.0 else 0
	_count[tag + ".korkan"] = maxi(int(_count.get(tag + ".korkan", 0)), feared)
	_count[tag + ".yarali"] = maxi(int(_count.get(tag + ".yarali", 0)), hurt)
	_count[tag + ".yaratik"] = get_nodes_in_group("enemies").size()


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
	var total: float = 21.0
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
				player.set("mana_shield_on", false)
			if el < 3.5:
				player.set("health", 2000.0)
			if el > 2.2 and not did.has("e"):
				did["e"] = true
				_log("tus kilidi=%s yuk=%s" % [player.call("_skill_keys_blocked"), player.get("assasin_dash2_charges")])
				player.set("facing", "left")
				player.call("_try_assasin_dash2")
				Input.action_press("move_left")
			if el > 2.6 and not did.has("birak"):
				did["birak"] = true
				Input.action_release("move_left")
			if el > 3.5 and not did.has("can"):
				did["can"] = true
				player.set("health", 500.0)
				player.set("_last_damage_taken_at_msec", -100000)
				player.call("take_damage", 10.0)
			if el > 4.6:
				player.set("health", 1900.0)
			if el > 7.5 and not did.has("oldur"):
				did["oldur"] = true
				for d in get_nodes_in_group("player_decoys"):
					_count["kaster.oldurmeden_can"] = snappedf(float(d.get("health")) / float(d.get("max_health")), 0.01)
					d.call("take_damage", 1.0e6)
			if el > 9.0 and not did.has("q"):
				did["q"] = true
				for e in get_nodes_in_group("enemies"):
					player.global_position = (e as Node2D).global_position + Vector2(-60.0, 0.0)
					break
				player.call("_activate_skill")
				_count["kaster.q_basi_can"] = _enemy_hp()
				Input.action_press("move_right")
			if el > 11.5 and not did.has("q_birak"):
				did["q_birak"] = true
				Input.action_release("move_right")
			if did.has("q") and player.call("assasin_ambush_active"):
				_count["kaster.kritik_son"] = _now()
				if not _count.has("kaster.kritik_bas"):
					_count["kaster.kritik_bas"] = _now()
		else:
			if el > 8.8 and not did.has("q_once"):
				did["q_once"] = true
				_count["kukla.q_basi_can"] = _enemy_hp()
			if el > 16.0 and not did.has("q_sonra"):
				did["q_sonra"] = true
				_count["kukla.q_sonu_can"] = _enemy_hp()
			player.set("max_health", 100000.0)
			player.set("health", 100000.0)
			if el > 1.0 and not did.has("setup") and rp != null:
				did["setup"] = true
				player.global_position = rp.global_position + Vector2(-420.0, 0.0)
				if spawner:
					var roster: Array = spawner.call("_spawnable_roster", 1)
					for i in 10:
						spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(200, 15))
				for e in get_nodes_in_group("enemies"):
					e.set("max_health", 1.0e6)
					e.set("health", 1.0e6)
					(e as Node2D).call("teleport_to", rp.global_position + Vector2(220.0 + randf() * 40.0, randf() * 80.0 - 40.0))
			if el > 6.0 and not did.has("vur"):
				for d in get_nodes_in_group("player_decoys"):
					did["vur"] = true
					d.call("take_damage", 400.0)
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


func _enemy_hp() -> float:
	var t: float = 0.0
	for e in get_nodes_in_group("enemies"):
		t += float(e.get("health"))
	return roundf(t)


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
