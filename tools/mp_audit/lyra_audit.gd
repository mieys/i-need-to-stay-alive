extends SceneTree

## Çok oyunculu denetim: LYRA R Meteor Patlaması - kaster HOST OLMAYAN oyuncu (final "Ateş ve Buz" açık).
## Beklenen: host kuklası meteor_ / meteorwalk_ klibini oynatır, iki elde büyü + göğe fırlayan korlar görünür, meteorlar küçük krater
## lekesi bırakmaz, her meteorun yerinde lav krateri açılır (in -> loop -> out) ve süre bitince silinir.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode lyra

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
	var clip: String = str((who.get("anim") as AnimatedSprite2D).animation)
	if clip.begins_with("meteor") and not str(_count.get(tag + ".klipler", "")).contains(clip):
		_count[tag + ".klipler"] = str(_count.get(tag + ".klipler", "")) + clip + " "
	_count[tag + ".son_klip"] = clip
	var fx: Node = null
	for c in who.get_children():
		if str(c.scene_file_path).ends_with("fx_buyucu_meteor_channel.tscn"):
			fx = c
	_count[tag + ".el_fx_kaldi"] = fx != null
	if fx != null:
		var hands: Node2D = fx.get_node("Hands")
		_count[tag + ".el_alfa"] = maxf(float(_count.get(tag + ".el_alfa", 0.0)), hands.modulate.a)
		_count[tag + ".aralik"] = fx.get("interval")
		for side in hands.get_children():
			for s in side.get_children():
				if (s as Sprite2D).texture.resource_path.ends_with("r_hand_bolt.png") and not s.has_meta("sayildi"):
					s.set_meta("sayildi", true)
					_count[tag + ".goge_kor"] = int(_count.get(tag + ".goge_kor", 0)) + 1
	var live: int = 0
	for c in current_scene.get_children():
		if str(c.scene_file_path).ends_with("fx_meteor_strike.tscn") and not c.has_meta("sayildi"):
			c.set_meta("sayildi", true)
			_count[tag + ".meteor"] = int(_count.get(tag + ".meteor", 0)) + 1
			if c.get("leave_crater") == true:
				_count[tag + ".lekeli_meteor"] = int(_count.get(tag + ".lekeli_meteor", 0)) + 1
		if str(c.get("kind")) == "buyucu_crater":
			live += 1
			if not c.has_meta("sayildi"):
				c.set_meta("sayildi", true)
				_count[tag + ".krater"] = int(_count.get(tag + ".krater", 0)) + 1
			var st: String = str((c.get("_sprite") as AnimatedSprite2D).animation)
			if not str(_count.get(tag + ".krater_klip", "")).contains(st):
				_count[tag + ".krater_klip"] = str(_count.get(tag + ".krater_klip", "")) + st + " "
	_count[tag + ".krater_kaldi"] = live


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
	var total: float = 14.0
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
			player.get("skill_evolutions")["buyucu_rf"] = true
			if el > 2.2 and not did.has("bas"):
				did["bas"] = true
				player.set("buyucu_variation_set", 1)
				player.call("_buyucu_try_activate_variation_r")
				_events.append([el, "kanal", player.get("_buyucu_meteor_channel_active")])
				_count["_kanal"] = player.get("_buyucu_meteor_channel_active")
			if el > 3.6 and not did.has("yuru"):
				did["yuru"] = true
				Input.action_press("move_left")
			if el > 4.4 and not did.has("birak"):
				did["birak"] = true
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
