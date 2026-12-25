extends SceneTree

## Çok oyunculu denetim: LYRA Q (elindeki kitap, scripts/fx_mage_swap.gd) - kaster HOST OLMAYAN oyuncu; dururken, koşarken ve art arda basar.
## Beklenen: host kuklasında kitap aynı kliplerde, kasterle yaklaşık aynı sürede görünür, sayfa renkleri aynı sırayla geçer,
## koşarken klip run_ / walk_ kalır (shrug_ yok) ve sonunda iki tarafta da asıl kareler geri gelir.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode lyra_q

const MageSwap := preload("res://scripts/fx_mage_swap.gd")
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
var _last_row: String = ""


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
	if clip.begins_with("shrug_"):
		_count[tag + ".shrug_VAR"] = true
	var tex: AtlasTexture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame) as AtlasTexture
	var shown: bool = tex != null and tex.atlas == MageSwap.Sheet
	if shown:
		var key: String = "%s.kitap.%s" % [tag, clip]
		_count[key] = snappedf(float(_count.get(key, 0.0)) + root.get_process_delta_time(), 0.001)
		var row: String = ["sade", "buz", "ates", "parlama"][int(tex.region.position.y) / 144]
		if row != _last_row:
			_count[tag + ".renkler"] = str(_count.get(tag + ".renkler", "")) + row + " "
		_last_row = row
	else:
		_last_row = ""
	_count[tag + ".kitap_acik_kaldi"] = anim.sprite_frames != load("res://assets/characters/buyucu_frames.tres")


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
	var total: float = 8.0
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
			if el > 2.0 and not did.has("dur"):
				did["dur"] = true
				_press(player)
			if el > 3.5 and not did.has("kos"):
				did["kos"] = true
				player.set("_run_combat_until_msec", Time.get_ticks_msec() + 60000)
				Input.action_press("move_right")
			if el > 4.0 and not did.has("kos_q"):
				did["kos_q"] = true
				_press(player)
			if el > 5.0 and not did.has("kos_bit"):
				did["kos_bit"] = true
				Input.action_release("move_right")
			if el > 5.8 and not did.has("seri1"):
				did["seri1"] = true
				_press(player)
			if el > 6.1 and not did.has("seri2"):
				did["seri2"] = true
				_press(player)
		elif el > 0.5 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-120.0, 0.0)
		for e in get_nodes_in_group("enemies"):
			if _role == "host":
				e.queue_free()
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


func _press(p: Node) -> void:
	p.set("skill_state", "ready")
	p.call("_activate_skill")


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
