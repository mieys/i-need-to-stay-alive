extends SceneTree

## Çok oyunculu denetim: YAY + ARCANE (BALANCE_REV 472) - silah HOST OLMAYAN oyuncuda. İstemcinin attığı ok sayısı host'ta görülenle
## karşılaştırılır (0-5 sn temel, 5-10 sn tüm geliştirmeler + fırtına); 10. sn'den sonra Arcane: yarık host'ta görünür, gerçek yaratık çekilir + hasar alır.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode yayarcane

## preload YOK: -s betikleri autoload'lardan önce derlenir - adlar düz yazıldı.
const HADIME := 14
const CLIENT_CHAR := 2
const SLOT_TOP := Vector2(0.0, -62.5) ## player.gd WEAPON_ICON_SLOTS[0] x 0,5 (asa ucunun kabaca yeri)

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _prev: Dictionary = {}
var _seeds: Dictionary = {}
var _mine: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _edge(key: String, on: bool) -> void:
	if on and not bool(_prev.get(key, false)):
		_count[key] = int(_count.get(key, 0)) + 1
		_events.append([_now(), key, int(_count[key])])
	_prev[key] = on


func _rise(key: String, value: int) -> void:
	var last: int = int(_prev.get(key, 0))
	if value > last:
		_count[key] = int(_count.get(key, 0)) + (value - last)
	_prev[key] = value


func _seen_node(n: Node) -> void:
	var phase: String = "temel" if _now() < 5.0 else ("tam" if _now() < 10.0 else "asa")
	if n.scene_file_path.ends_with("arrow_projectile.tscn"):
		_add.call_deferred("ok." + phase)
	elif n.get_script() != null and str(n.get_script().resource_path).ends_with("fx_enchant_sprite.gd"):
		_add.call_deferred("fx." + str(n.get("sheet")))


func _add(k: String) -> void:
	_count[k] = int(_count.get(k, 0)) + 1


var _pos: Dictionary = {}
var _pos_t: float = 0.0


func _sample(_player: Node2D) -> void:
	if _role != "host" or _now() - _pos_t < 0.05:
		return
	var dt: float = _now() - _pos_t
	_pos_t = _now()
	var fast: int = 0
	var lost: float = 0.0
	for e in _mine:
		if is_instance_valid(e):
			var p: Vector2 = e.global_position
			if _pos.has(e) and p.distance_to(_pos[e]) / dt > 170.0:
				fast += 1
			_pos[e] = p
			lost += 1.0e7 - float(e.get("health"))
	_max("host.birden_cekilen" if _now() > 10.5 else "host.yay_hizli", fast)
	_max("host.kayip_can_yay" if _now() < 10.0 else "host.kayip_can_toplam", int(lost))


func _max(key: String, v: int) -> void:
	_count[key] = maxi(int(_count.get(key, 0)), v)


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
	if _role == "client":
		## tek silah: yalnız asa (başlangıç silahı yaratıkları başka hedefe kilitlemesin)
		for w in (player.get("owned_weapon_nodes") as Array).duplicate():
			if is_instance_valid(w):
				w.queue_free()
		(player.get("owned_weapon_nodes") as Array).clear()
		## defter önce (çağıranlar gibi): _apply_enchant_to_weapon kayıttan özelliği takar (EnchantDefs.ensure_trait)
		_gm.set("owned_weapons", [{"key": "yay", "level": 1}])
		player.call("buy_weapon_copy", "yay", 1)
	await _until(func(): return get_nodes_in_group("remote_players").size() >= 1, 20.0)
	if _role == "host":
		FileAccess.open(_dir.path_join("ready.flag"), FileAccess.WRITE).close()
	else:
		await _until(func(): return FileAccess.file_exists(_dir.path_join("ready.flag")), 30.0)
	_log("karakter %s, silahlar %s" % [str(_gm.get("selected_char_id")), str(_gm.get("owned_weapons"))])
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	current_scene.child_entered_tree.connect(_seen_node)
	var did: Dictionary = {}
	var total: float = 18.0
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= total:
			break
		var siege: Variant = load("res://scripts/house_siege.gd").live
		if siege != null and is_instance_valid(siege):
			siege.set("ward_down", true)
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
			if el > 5.0 and not did.has("final"):
				did["final"] = true
				var ow: Array = _gm.get("owned_weapons")
				ow[0]["enchant"] = {"id": "uclu_ok", "ups": [0, 1, 2, 3], "final": true}
				player.call("_apply_enchant_to_weapon", 0)
			if el > 10.0 and not did.has("asa"):
				did["asa"] = true
				for w in (player.get("owned_weapon_nodes") as Array).duplicate():
					if is_instance_valid(w):
						w.queue_free()
				(player.get("owned_weapon_nodes") as Array).clear()
				_gm.set("owned_weapons", [{"key": "arcane", "level": 1}])
				player.call("buy_weapon_copy", "arcane", 1)
				_gm.get("owned_weapons")[0]["enchant"] = {"id": "yankilanan_buyu", "ups": [0, 1, 2, 3], "final": true}
				player.call("_apply_enchant_to_weapon", 0)
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-90.0, 0.0)
			for e in get_nodes_in_group("enemies"):
				if (e as Node2D).global_position.distance_to(rp.global_position) < 700.0:
					(e as Node2D).global_position += Vector2(0.0, 2600.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var before: Array = get_nodes_in_group("enemies")
				for k in 8:
					spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(130.0 + 14.0 * float(k % 3), -40.0 + 11.0 * float(k)))
				for e in get_nodes_in_group("enemies"):
					if not before.has(e):
						_mine.append(e)
						e.set("max_health", 1.0e7)
						e.set("health", 1.0e7)
				_log("yaratik %d" % _mine.size())
		_sample(player)
		await process_frame
	var out := FileAccess.open(_dir.path_join(_role + ".json"), FileAccess.WRITE)
	out.store_string(JSON.stringify({"role": _role, "events": _events, "count": _count}))
	out.close()
	var keys: Array = _count.keys()
	keys.sort()
	for k in keys:
		_log("ÖZET sayı %-28s %d" % [str(k), int(_count[k])])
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


## Açılış sahnesini (madde 313, HouseIntro) bitirir - madde 419 (madde 349 tuzağı): yoksa GameManager.invasion_pending true kalır,
## enemy_spawner._process (yaratık senkronu dahil) HİÇ çalışmaz ve istemci yaratıkları donuk kalır (denetim sahte sonuç verir).
func _finish_house_intro() -> void:
	var scene: Node = current_scene
	var intro: Node = scene.get_node_or_null("HouseInterior/HouseIntro") if scene else null
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0) ## HouseIntro.Phase.DONE
	root.get_node("GameManager").set("invasion_pending", false)
