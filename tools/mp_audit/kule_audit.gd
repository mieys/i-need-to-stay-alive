extends "res://tools/mp_audit/kale_audit.gd"

## Kale kulesine silah (madde 1388): HOST OLMAYAN oyuncu kuleye silah koyar -> host'ta kukla görünür, silah yaratık vurur,
## yükseltme iki uçta aynı, kule yıkılınca silah sahibine döner.
const TIMES := [2.5, 5.0, 8.0, 10.0, 12.5, 14.5]


func _kule() -> Node2D:
	for t in get_nodes_in_group("ally_towers"):
		if int(t.get("index")) == 0:
			return t
	return null


func _satir(el: float, player: Node2D) -> void:
	var m: Node = get_first_node_in_group("weapon_stands_mgr")
	var t: Node2D = _kule()
	if m == null or t == null:
		_log("t%.1f YUVA YOK" % el); return
	var row: Dictionary = m.stands.get(101, {})
	var pup: Node = m.puppet_for(101)
	var foe: Array = []
	for e in get_nodes_in_group("enemies"):
		if not e.is_in_group("mission_copies") and not e.is_in_group("forest_boss") and e.global_position.distance_to(t.global_position) < 260.0:
			foe.append(roundf(float(e.get("health"))))
	_log("t%.1f yuva=%s sahip=%s kukla=%s gercek=%s sv=%d olu=%s doku=%s elde=%d bekleyen=%d yaratik=%s" % [el, str(row.get("w_key")), "ben" if m.my_entries.has(101) else "baska/bos",
			pup != null, is_instance_valid(t.mount.real_weapon), t.level, t.is_dead, t._body.texture.resource_path.get_file(), player.owned_weapon_nodes.size(), m._waiting.size(), str(foe.slice(0, 4))])


func _kamp_loop(player: Node2D) -> void:
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= 15.0:
			break
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
		var t: Node2D = _kule()
		if _role == "host":
			player.global_position = Vector2(1200, 1256)
			if el > 3.5 and not did.has("y"):
				did["y"] = true
				spawner.call("_spawn_regular_at", "slime1", t.global_position + Vector2(90, 30), 1, 1, false)
			if el > 9.0 and not did.has("u"):
				did["u"] = true
				t.call("upgrade")
				get_first_node_in_group("koridor_savasi").set("_sync", 0.0)
			if el > 11.5 and not did.has("d"):
				did["d"] = true
				t.call("take_siege_damage", 1.0e6)
		else:
			player.global_position = t.global_position + (Vector2(-34, 20) if el < 2.0 else Vector2(-700, 300))
			if el > 0.5 and not did.has("s"):
				did["s"] = true
				if player.call("buy_weapon_copy", "yay", 1, true):
					_gm.owned_weapons = [{"key": "yay", "level": 1}]
			if el > 1.5 and not did.has("k"):
				did["k"] = true
				var m: Node = get_first_node_in_group("weapon_stands_mgr")
				_log("koy -> '%s'" % m.call("request_weapon", m.call("nearest_stand", player.global_position), player, _gm.owned_weapons.size() - 1))
		for s: float in TIMES:
			if el >= s and not did.has(s):
				did[s] = true
				_satir(s, player)
		await process_frame
	await _wait(0.5)
