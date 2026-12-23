extends SceneTree

## Kale Kuşatması dalgaları: dalga no + geri sayım, orman bossu (savaş / sıfırlanma / güç), kutu altını, takım güçlenmesi iki uçta aynı mı.
const HADIME := 1
const CLIENT_CHAR := 2
const MARKS := [2.0, 5.0, 8.5, 12.0, 13.3, 14.0, 18.0, 21.0]

var _role: String = OS.get_environment("MP_ROLE")
var _dir: String = OS.get_environment("MP_DIR")
var _port: int = int(OS.get_environment("MP_PORT")) if OS.get_environment("MP_PORT") != "" else 7861
var _nm: Node
var _gm: Node
var _events: Array = []
var _t0: int = 0
var _count: Dictionary = {}
var _last: Dictionary = {}
var _p0: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("MP[%s] %s" % [_role, s])


func _now() -> float:
	return snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.01)


func _snap(el: float) -> void:
	var out: Array = ["dalga=%d" % int(_gm.get("castle_wave")), "bitis=%.0f" % float(_gm.get("castle_wave_ends_at"))]
	for e in get_nodes_in_group("forest_boss"):
		out.append("orman{savas=%s can=%.0f/%.0f kalkan=%.0f kat=%d hasar=%.2f yer=%s p2=%s olu=%s}" % [e.is_in_group("boss"), e.health, e.max_health, e.item_shield_max,
				e._current_tier, float(e.get_meta("boss_damage_mult", 0.0)), (e.global_position as Vector2).round(), str(e._abilities._boss_kit._phase2) if e._abilities != null else "?", e.is_dead])
	for e in get_nodes_in_group("boss"):
		if not e.is_in_group("forest_boss"):
			out.append("boss{%s can=%.0f kat=%d}" % [e.get_meta("creature_id", "?"), e.max_health, e._current_tier])
	for e in get_nodes_in_group("castle_core") + get_nodes_in_group("base_towers"):
		out.append("%s=%.0f" % [e.name, e.max_health])
	out.append("altin=%d kutu=%d" % [get_nodes_in_group("gold_drops").size(), get_nodes_in_group("forest_crates").size()])
	var runes: Node = get_first_node_in_group("rune_pads_mgr")
	out.append("run=%s" % (str((runes.get("pads") as Array).map(func(d): return [d["key"], snappedf(d["progress"], 0.01), snappedf(d["rest"], 0.1), snappedf(d["node"].get("_flash"), 0.1)])) if runes else "YOK"))
	var p: Node = current_scene.get_node_or_null("Player")
	var war: Node = get_first_node_in_group("koridor_savasi")
	if war:
		var champs: Array = []
		for i in (war.get("slots") as Array).size():
			var c: Node = war.call("champion", i)
			champs.append("%d:yok(%.0f)" % [i, float(war.get("slots")[i]["left"])] if c == null \
					else "%d:%s can=%.0f/%.0f+%.0f" % [i, (c.get("global_position") as Vector2).round(), c.get("health"), c.get("max_health"), c.get("shield")])
		var towers: Array = get_nodes_in_group("ally_towers").map(func(t): return roundf(t.get("health")))
		out.append("koridor{kat=%d run=%.2f %s kule=%s}" % [war.get("tier"), war.get("rune_power"), ", ".join(champs), str(towers)])
	else:
		out.append("koridor=YOK")
	out.append("guc=%s" % str(p.get("team_boons")))
	out.append("kart=%s" % str(p.get("upgrade_log")))
	var lbl: Node = current_scene.find_child("EndlessLabel", true, false)
	out.append("yazi=%s" % (lbl.text if lbl else "YOK"))
	_log("t%.1f %s" % [el, " | ".join(out)])


func _run() -> void:
	await process_frame
	_nm = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	if has_method("_legacy"):
		load("res://scripts/map_profiles.gd").set("legacy_siege", true)
	if _role == "host":
		if not _nm.call("host_lan", _port, "Host", HADIME):
			_log("HATA host_lan"); quit(1); return
		await _until(func(): return _nm.get("lobby_players").size() >= 2 and _nm.call("all_players_ready"), 40.0)
		_gm.set("selected_map", "iki_ada")
		_gm.set("difficulty", 3)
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
	if has_method("_kamp_loop"):
		await call("_kamp_loop", player)
		quit(); return
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var total: float = 22.0
	var home := Vector2(2128, 480)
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
		player.set("item_shield_max", 4000.0)
		player.set("item_shield_hp", 4000.0)
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
		if _role != "host" and el > 3.0 and el < 15.0:
			player.global_position = Vector2(2128, 1376)          ## rünü HOST OLMAYAN oyuncu doldurur (10 sn)
		if _role == "host":
			var fb: Node = get_first_node_in_group("forest_boss")
			if el > 2.2 and el < 6.0:
				player.global_position = home + Vector2(-110, 50)
			if el > 4.0 and not did.has("yara") and fb:
				did["yara"] = true
				fb.item_shield_hp = 0.0
				fb.health = fb.max_health * 0.4
			if el > 6.0 and not did.has("kac"):
				did["kac"] = true
				player.global_position = Vector2(1064, 1256)
			if el > 9.5 and not did.has("kutu"):
				did["kutu"] = true
				for c in get_nodes_in_group("forest_crates").slice(0, 1):
					c.take_damage(1.0e9)
			if el > 12.5 and not did.has("ilerle"):
				did["ilerle"] = true
				spawner.call("debug_jump_to_tier", 5)
			if el > 18.5 and not did.has("kes") and fb:
				did["kes"] = true
				fb.last_attacker_peer_id = 1
				fb.die()
		var war: Node = get_first_node_in_group("koridor_savasi")
		if war:
			var first: Node2D = war.call("champion", 0) as Node2D
			if first and float(first.get("_anim_length")) > 0.0:
				_count["sampiyon_anim_kare"] = int(_count.get("sampiyon_anim_kare", 0)) + 1
			if _role == "host":
				if el > 2.5 and not did.has("cik"):
					did["cik"] = true
					for slot in war.get("slots"):
						slot["left"] = 0.05
				if el > 9.0 and el < 12.0 and first:
					player.global_position = first.global_position + Vector2(0, 40)
				if el > 15.0 and not did.has("oldur"):
					var last: Node = war.call("champion", 2)
					if last:
						did["oldur"] = true
						last.call("take_damage", 1.0e12)
			elif el > 7.0 and first and not did.has("vur"):
				did["vur"] = true
				first.call("take_damage", 500.0)
		for m: float in MARKS:
			if el >= m and not did.has(m):
				did[m] = true
				_snap(m)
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
