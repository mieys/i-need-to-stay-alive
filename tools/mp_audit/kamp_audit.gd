extends "res://tools/mp_audit/kale_audit.gd"

## Asker üssü (madde 1375, 1395): işçi yeri + Kaynak iki uçta aynı mı; HOST OLMAYAN oyuncu menüden işçi / asker / tamir / satış yapar.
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
	var kule: Array = get_nodes_in_group("ally_towers").map(func(t): return [roundi(t.health), t.level, roundi(t.shield)])
	_log("t%.1f kaynak=%d menu=%s ev=%d kule=%s isci=%s altin=%d" % [el, m.kaynak, m._menu.visible, roundi(load("res://scripts/house_siege.gd").live.hp), kule,
			str(m.workers.map(func(w): return [snappedf(w.t, 0.1), w.global_position.round()])), int(_gm.get("gold")) - int(_last.get("gold0", 0))])
	_log("t%.1f %s" % [el, _army_line()])


func _kamp_loop(player: Node2D) -> void:
	var m: Node = get_first_node_in_group("kale_kampi_mgr")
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
			if el > 3.0 and not did.has("hasar"):
				did["hasar"] = true
				get_nodes_in_group("ally_towers")[0].call("take_siege_damage", 1500.0)
				load("res://scripts/house_siege.gd").live.hp = 200.0
				load("res://scripts/house_siege.gd").live.call("_broadcast_state")
				get_first_node_in_group("koridor_savasi").set("_sync", 0.0)
			player.global_position = Vector2(1200, 1256)
		else:
			var yer: Vector2 = m.info["cadirlar"][0] if el < 6.5 else (m.info["depo"] if el < 9.5 else m.info["araba"])
			player.global_position = yer + Vector2(0, 10) if el < 12.0 else Vector2(1200, 1256)
			for adim: Array in [[5.0, 1], [5.5, 2], [8.0, 3], [10.0, 4], [10.4, 5]]:
				if el > adim[0] and not did.has(adim):
					did[adim] = true
					m.call("press", adim[1])
		for t: float in TIMES:
			if el >= t and not did.has(t):
				did[t] = true
				_snap(t)
		await process_frame
	await _wait(1.0)
