extends "res://tools/mp_audit/kale_audit.gd"

## Kale kampı (madde 1375): işçi yeri + Kaynak iki uçta aynı mı, HOST OLMAYAN oyuncu odun keser / işçi alır / satar, altın eşit mi.
const TIMES := [2.0, 4.5, 7.0, 9.0, 11.0, 13.0, 16.0]


func _army_line() -> String:
	var a: Node = get_first_node_in_group("kale_ordu_mgr")
	if a == null:
		return "ORDU YOK"
	var ids: Array = a.units.keys()
	ids.sort()
	return "asker=%d sira=%d %s" % [a.alive_count(), a.next_lane, str(ids.map(func(i): return [i, a.units[i].lane, Vector2i(a.units[i].global_position), a.units[i].state]))]


func _snap(el: float) -> void:
	var m: Node = get_first_node_in_group("kale_kampi_mgr")
	if m == null:
		_log("t%.1f KAMP YOK" % el); return
	var rp: Node = get_first_node_in_group("remote_players")
	var me: Node = current_scene.get_node("Player")
	_log("t%.1f kaynak=%d isci=%s altin=%d ben=%s uzak=%s agac=%s" % [el, m.kaynak, str(m.workers.map(func(w): return [snappedf(w.t, 0.1), w.global_position.round(), str(w._anim.animation)])),
			int(_gm.get("gold")) - int(_last.get("gold0", 0)), str(me.anim.animation), (str(rp.anim.animation) + ("*" if rp.anim.is_playing() else "")) if rp else "YOK",
			str(get_first_node_in_group("forest_trees_mgr").call("broken_indices"))])
	_log("t%.1f %s" % [el, _army_line()])
	var sm: Node = get_first_node_in_group("weapon_stands_mgr")
	_log("t%.1f yuvalar=%s silahim=%d" % [el, "YOK" if sm == null else str(sm.stands.keys().map(func(k): return [k, sm.stands[k]["w_key"]])), (_gm.get("owned_weapons") as Array).size()])


func _kamp_loop(player: Node2D) -> void:
	var m: Node = get_first_node_in_group("kale_kampi_mgr")
	var tree: Vector2 = load("res://scripts/kale_vadisi_meta.gd").ORMAN_AGACLARI[3][0]
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	_t0 = Time.get_ticks_msec()
	_gm.set("passive_gold_enabled", false)
	_last["gold0"] = int(_gm.get("gold"))
	var did: Dictionary = {}
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= 17.0:
			break
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
		if _role == "host":
			if el > 0.5 and not did.has("ver"):
				did["ver"] = true
				m.call("add_resource", 200)
			if el > 11.5 and not did.has("yaratik"):
				did["yaratik"] = true
				spawner.call("debug_jump_to_tier", 1)
				for e in get_nodes_in_group("enemies"):
					if e.has_method("take_damage_host") and not e.is_in_group("mission_copies") and not e.is_in_group("forest_boss"):
						e.global_position = Vector2(1067, 700)
			player.global_position = Vector2(1200, 1256)
		else:
			if el > 1.0 and el < 8.0:
				player.global_position = tree + Vector2(0, 14) - Vector2(0, 12.75)
			if el > 8.2 and not did.has("al"):
				did["al"] = true
				m.call("request", 1)
			if el > 8.6 and not did.has("manga"):
				did["manga"] = true
				m.call("request", 4)
			if el > 9.4 and not did.has("kule"):
				did["kule"] = true
				_log("silah oncesi dugum=%s kayit=%s" % [str(player.get("owned_weapon_nodes").map(func(w): return w.get_meta("shop_key", "?"))), str(_gm.get("owned_weapons"))])
				(_gm.get("owned_weapons") as Array).clear()
				player.call("buy_weapon_copy", "tabanca", 1, true)
				(_gm.get("owned_weapons") as Array).append({"key": "tabanca", "level": 1})
				var sm: Node = get_first_node_in_group("weapon_stands_mgr")
				_log("kule istegi=%s" % ("YOK" if sm == null else str(sm.call("request_weapon", 101, player, (_gm.get("owned_weapons") as Array).size() - 1))))
			if el > 10.0 and not did.has("sat"):
				did["sat"] = true
				m.call("request", 2)
		for t: float in TIMES:
			if el >= t and not did.has(t):
				did[t] = true
				_snap(t)
		await process_frame
	await _wait(1.0)
