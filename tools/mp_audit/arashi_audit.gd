extends SceneTree

## Çok oyunculu denetim: ARASHI KEN - Arashi HOST OLMAYAN oyuncu. Beklenen: hostta kukla aynı klipleri oynatır, rüzgar efektleri çıkar,
## yaratıklar hostta hasar alır, hortum hostta açılır, yaratıkları kaldırır, bitince düşürür. MP_N = yaratık sayısı (kare süresi de yazılır).
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode arashi [-N 300]

const HOST_CHAR := 13
const CLIENT_CHAR := 18

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _n: int = int(OS.get_environment("MP_N")) if OS.get_environment("MP_N") != "" else 70
var _nm: Node
var _gm: Node
var _t0: int = 0
var _count: Dictionary = {}
var _frames: Dictionary = {"once": [], "vurus": [], "hortum": [], "sonra": []}


func _initialize() -> void:
	node_added.connect(_on_node)
	_run.call_deferred()


func _ses(n: Variant) -> void:
	if not is_instance_valid(n) or n.get("stream") == null:
		return
	var p: String = (n.get("stream") as Resource).resource_path
	if p.contains("/skills/arashi_ken/") or p.contains("/skills/pixie/"):
		var k: String = "ses." + p.trim_prefix("res://assets/audio/skills/")
		_count[k] = int(_count.get(k, 0)) + 1


func _on_node(n: Node) -> void:
	if n is AudioStreamPlayer2D or n is AudioStreamPlayer:
		_ses.call_deferred(n)
	var p: String = n.scene_file_path
	if p.contains("fx_arashi_"):
		var k: String = "fx." + p.get_file().get_basename()
		_count[k] = int(_count.get(k, 0)) + 1


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _arashi(player: Node2D) -> Node2D:
	if _role == "client":
		return player
	for r in get_nodes_in_group("remote_players"):
		return r as Node2D
	return null


func _sample(body: Node2D) -> void:
	if body == null:
		return
	var a: AnimatedSprite2D = body.get_node_or_null("AnimatedSprite2D")
	if a != null:
		for pre: String in ["punchr_", "punchl_", "clap_", "flip_", "kick_", "spink_", "slam_", "spin_"]:
			if String(a.animation).begins_with(pre):
				_count["klip." + pre] = int(_count.get("klip." + pre, 0)) + 1
	_count["kalkma_en_cok"] = minf(float(_count.get("kalkma_en_cok", 0.0)), snappedf(float(body.get("leap_lift")), 0.1))
	var t: Node = body.get_node_or_null("ArashiHortum")
	if t != null:
		if t.get("running") == true:
			_count["hortum.tasinan"] = maxi(int(_count.get("hortum.tasinan", 0)), int(t.call("count")))
			_count["hortum.genis"] = t.get("wide")
			_count["hortum.ceken"] = t.get("pull")
		_count["hortum.son_acik"] = t.get("running")
		_count["hortum.son_tutulan"] = t.call("count")
	var hurt: int = 0
	var stun: int = 0
	for e in get_nodes_in_group("enemies"):
		hurt += 1 if float(e.get("health")) < float(e.get("max_health")) - 1.0 else 0
		stun += 1 if e.get("is_stunned") == true else 0
	_count["yarali"] = maxi(int(_count.get("yarali", 0)), hurt)
	_count["sersem"] = maxi(int(_count.get("sersem", 0)), stun)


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
	Engine.max_fps = 0
	var did: Dictionary = {}
	var last: int = Time.get_ticks_usec()
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= 23.0:
			break
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		player.set("max_health", 1.0e6)
		player.set("health", 1.0e6)
		var body: Node2D = _arashi(player)
		if _role == "client":
			if not did.has("kur"):
				did["kur"] = true
				player.set("level", 20)
				player.set("damage_bonus", 50.0)
				player.global_position = Vector2(974.0, 876.0)
				player.set("item_shield_max", 5000.0)
				player.set("item_shield_hp", 5000.0)
				player.set("facing", "right")
				player.call("apply_skill_evolution", "arashi_r1", true)
				player.call("apply_skill_evolution", "arashi_r2", true)
				player.call("apply_skill_evolution", "arashi_rf", true)
			for step: Array in [["q1", "skill", 6.0], ["q2", "skill", 7.0], ["q3", "skill", 8.0], ["sifir", "", 8.8], ["e1", "skill2", 9.0], ["eq1", "skill", 9.15], ["sol", "", 9.7], ["e2", "skill2", 10.0], ["eq2", "skill", 10.15],
					["sag", "", 10.7], ["e3", "skill2", 11.0], ["eq3", "skill", 11.15], ["r", "skill3", 12.0], ["r_bit", "", 18.5]]:
				var nm: String = step[0]
				if el > float(step[2]) and not did.has(nm):
					did[nm] = true
					if step[1] != "":
						Input.action_press(step[1])
						_log("bas %s el=%.2f q=%s adim=%s e=%s r=%s klip=%s" % [nm, el, player.get("skill_state"), player.get("_ark_step"), player.get("skill2_state"), player.get("skill3_state"), player.get("_ark_pose")])
					elif nm == "sifir":
						player.set("skill_state", "ready")
						player.set("skill_timer", 0.0)
					elif nm == "r_bit":
						player.call("_cancel_active_skill3_early")
					else:
						player.set("facing", "left" if nm == "sol" else "right")
						player.set("skill2_state", "ready")
				elif step[1] != "" and el > float(step[2]) + 0.08 and not did.has(nm + "_birak"):
					did[nm + "_birak"] = true
					Input.action_release(step[1])
		elif el > 2.0 and not did.has("setup") and body != null:
			did["setup"] = true
			player.global_position = body.global_position + Vector2(-420.0, 0.0)
			var roster: Array = spawner.call("_spawnable_roster", 1)
			for i in _n:
				spawner.call("debug_spawn_creature", roster[0], 1, 1, body.global_position + Vector2(200, 15))
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				(e as Node2D).call("teleport_to", body.global_position + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 260.0))
		_sample(body)
		await process_frame
		var now: int = Time.get_ticks_usec()
		if el > 4.0:
			(_frames["once" if el < 6.0 else ("vurus" if el < 12.0 else ("hortum" if el < 18.5 else "sonra"))] as Array).append(float(now - last) / 1000.0)
		last = now
	var keys: Array = _count.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET %-28s %s" % [str(k), str(_count[k])])
	for ph: String in _frames:
		var a: Array = _frames[ph]
		a.sort()
		var sum: float = 0.0
		for v: float in a:
			sum += v
		if not a.is_empty():
			_log("KARE %-7s n=%d ort=%.2f ms p95=%.2f p99=%.2f maks=%.1f" % [ph, a.size(), sum / a.size(), a[int(a.size() * 0.95)], a[int(a.size() * 0.99)], a[a.size() - 1]])
	_log("bitti yaratik=%d" % get_nodes_in_group("enemies").size())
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


func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
