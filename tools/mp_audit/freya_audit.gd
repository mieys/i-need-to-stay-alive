extends SceneTree

## Çok oyunculu denetim: FREYA E basılı tut-bırak (madde 1017) - kaster HOST OLMAYAN oyuncu.
## Beklenen: host kuklası şarjda wallhold_ klibi + şarj durumu (el parıltısı) gösterir, sonra temizler; duvar kopyası kasterle aynı menzil / konum,
## yolundaki yaratığı host iter, hasarı kaster verir.
## Pembe Zırh pasifi (madde 1037): kaster 5,5. sn'de hasar alır, 7. sn'de zırhı kırılır; host kuklasında aynı değer + çubuk + görüntü, sonra kıymık.
## Süper Uçuş (madde 1041): 8-9,5 sn arası uçar; host kuklasında cam disk görünür, iz uzar, sonunda kaybolur.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/mp_audit/run_audit.ps1 -Mode freya

const HADIME := 14
const CLIENT_CHAR := 16

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _e0: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _sample() -> void:
	for w in get_nodes_in_group("pembe_walls"):
		if int(w.get("wall_id")) == 1 and not _count.has("duvar"):
			_count["duvar"] = "menzil %.2f konum %s yon %s" % [w.get("reach"), (w as Node2D).global_position.round(), w.get("dir")]
	if _role == "host":
		for r in get_nodes_in_group("remote_players"):
			var clip: String = str((r.get("anim") as AnimatedSprite2D).animation)
			var st: Array = r.call("pembe_fx_state")
			var drv: Node = r.get_node_or_null("PembeFxDriver")
			if clip.begins_with("wallhold_"):
				_count["kukla.klip"] = clip
			if bool(st[3]):
				_count["kukla.sarj_kare"] = int(_count.get("kukla.sarj_kare", 0)) + 1
				if drv != null and bool(drv.get("_c_on")):
					_count["kukla.el_parilti"] = true
					_count["kukla.gosterge_yok"] = drv.get("aim") == null
			_count["kukla.son_sarj"] = bool(st[3])
			var av: Vector2 = r.call("pembe_armor_values")
			var afx: Node = (r.get("anim") as Node).get_node_or_null("PembeArmorFx")
			if av.x > 0.0:
				_count["kukla.zirh_enaz"] = minf(float(_count.get("kukla.zirh_enaz", 1.0e9)), av.x)
				_count["kukla.zirh_max"] = av
				_count["kukla.zirh_cubuk"] = r.get("overhead_bar").get("armor_current") == av.x
				_count["kukla.zirh_gorunur"] = afx != null and (afx as CanvasItem).visible and float(afx.call("light_strength")) > 0.0
			elif afx != null and not (afx.get("_shards") as Array).is_empty():
				_count["kukla.zirh_kiymik"] = true
			_count["kukla.son_zirh"] = av.x
			var disk: Node2D = (r.get("anim") as Node).get_node_or_null("PembeDisc") as Node2D
			if disk != null and disk.visible:
				_count["kukla.disk_kare"] = int(_count.get("kukla.disk_kare", 0)) + 1
				_count["kukla.disk_iz"] = maxf(float(_count.get("kukla.disk_iz", 0.0)), (drv.call("_trail_at", float(drv.get("_t")) - 0.5) as Vector2).distance_to((drv.get("_hist") as Array)[-1][1]))
			_count["kukla.son_disk"] = disk != null and disk.visible
			_count["kukla.son_klip"] = clip
		for e in get_nodes_in_group("enemies"):
			if _e0 != Vector2.ZERO and not _count.has("duvar"):
				e.call("teleport_to", _e0)
			_count["yaratik.can_kaybi"] = 1.0e7 - float(e.get("health"))
			_count["yaratik.kaydi"] = ((e as Node2D).global_position - _e0).round()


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
	var total: float = 11.5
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
			if el > 3.5 and not did.has("bas"):
				did["bas"] = true
				player.set("facing", "right")
				Input.action_press("skill2")
			if el > 4.3 and not did.has("birak"):
				did["birak"] = true
				_count["kaster.sarj"] = "menzil %.2f sarj %s" % [player.get("_pembe_wall_reach"), player.get("_pembe_charging")]
				Input.action_release("skill2")
			if el > 5.5 and not did.has("zirh_vur"):
				did["zirh_vur"] = true
				var hp0: float = player.get("health")
				player.call("take_damage", float(player.get("_pembe_armor_max")) * 0.5)
				_count["kaster.zirh"] = "%s can_kaybi %.1f" % [player.call("pembe_armor_values"), hp0 - float(player.get("health"))]
			if el > 7.0 and not did.has("zirh_kir"):
				did["zirh_kir"] = true
				player.call("take_damage", 5000.0)
				_count["kaster.zirh_son"] = player.call("pembe_armor_values")
			if el > 8.0 and not did.has("ucus"):
				did["ucus"] = true
				player.call("_skill_pembe_flight")
				Input.action_press("move_left")
			if el > 9.5 and not did.has("ucus_son"):
				did["ucus_son"] = true
				Input.action_release("move_left")
				player.call("_end_pembe_flight")
		elif el > 1.0 and not did.has("setup") and rp != null:
			did["setup"] = true
			player.global_position = rp.global_position + Vector2(-160.0, 0.0)
			if spawner:
				var roster: Array = spawner.call("_spawnable_roster", 1)
				var n: int = int(spawner.call("debug_spawn_creature", roster[0], 1, 1, rp.global_position + Vector2(80, 15)))
				_events.append([el, "ev.yaratik", n])
			for e in get_nodes_in_group("enemies"):
				e.set("max_health", 1.0e7)
				e.set("health", 1.0e7)
				e.set("speed", 0.0)
				(e as Node2D).call("teleport_to", rp.global_position + Vector2(80.0, 15.0))
				_e0 = rp.global_position + Vector2(80.0, 15.0)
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
