extends "res://tools/mp_audit/kale_audit.gd"

## Tek yol: kilit sırası, HOST OLMAYAN oyuncunun kule hasarı, mola, güç, askerler, bizim kule topu ve kale sonu iki uçta aynı mı.
const TIMES := [1.5, 4.0, 6.5, 9.0, 12.0, 15.0, 18.0, 19.6, 20.6, 23.0]
var _shots: int = 0
var _casts: int = 0
var _flames: int = 0
var _rows: Dictionary = {}
var _locks: Dictionary = {}
var _marks: Dictionary = {}


func _foes() -> Array:
	var list: Array = get_nodes_in_group("base_towers")
	list.sort_custom(func(a, b): return int(a.target_index) < int(b.target_index))
	return list


func _line(el: float, player: Node2D) -> void:
	var war: Node = get_first_node_in_group("koridor_savasi")
	var army: Node = get_first_node_in_group("kale_ordu_mgr")
	var core: Node = get_first_node_in_group("castle_core")
	var ids: Array = army.units.keys()
	ids.sort()
	_log("t%.1f hedef='%s' mola=%.0f kule=%s kale=%s" % [el, war.call("goal_text"), war.get("calm"),
			str(_foes().map(func(t): return "%s%.3f%s" % ["K" if t.locked else "", t.health / t.max_health, ("X" if t.is_dead else "") + "/k%.2f" % (t.shield / maxf(t.max_shield, 1.0))])),
			"YOK" if core == null else "%s%.3f/%.0f" % ["K" if core.locked else "", core.health / core.max_health, core.max_health]])
	_log("t%.1f bizim=%s ok=%d lich=%d alev=%d yon=%s asker=%s" % [el, str(get_nodes_in_group("ally_towers").map(func(t): return roundf(t.health))), _shots, _casts, _flames, str(_rows.keys()),
			str(ids.map(func(i): return [i, Vector2i(army.units[i].global_position), roundf(army.units[i].health)]))])
	_log("t%.1f guc=%s kardes=%d run=%s oyunbitti=%s" % [el, str(player.get("team_boons")), (war.get("slots") as Array).size(), get_first_node_in_group("rune_pads_mgr") != null, str(_gm.get("is_game_over"))])

	var mgr: Node = war.get("_assault_mgr")
	var house: Object = load("res://scripts/house_siege.gd").get("live")
	var flags: int = 0
	var bearers: int = 0
	for e: Node in get_nodes_in_group("kale_sancak"):
		bearers += 1
		flags += 1 if e.get_node_or_null("Sancak") != null else 0
	_log("t%.1f saldiri=%s sancakli=%d/%d ev=%.0f/%.0f isik=%d" % [el, str(mgr.call("state")) if mgr != null else "YOK", flags, bearers,
			float(house.get("hp")) if house != null else -1.0, float(house.get("shield")) if house != null else -1.0,
			get_nodes_in_group("enemies").size()])
	var forest: Array = []
	var named: Array = []
	for e: Node in get_nodes_in_group("enemies"):
		if not e.has_meta("network_enemy_id") or e.get("is_dead") == true or e.is_in_group("guards"):
			continue
		var id: int = int(e.get_meta("network_enemy_id"))
		var at: Vector2 = (e as Node2D).global_position
		if at.y < 1040.0 and at.y > 500.0 and at.x > 1550.0:
			forest.append("%d:%d,%d" % [id, int(at.x), int(at.y)])
		if e.is_in_group("kale_sancak"):
			named.append("%d%s" % [id, "+bayrak" if e.get_node_or_null("Sancak") != null else "-bayrak"])
	forest.sort()
	named.sort()
	_log("t%.1f orman=%s" % [el, ";".join(PackedStringArray(forest))])
	_log("t%.1f sancaklar=%s yazi_orman=%d isaret_fx=%d yazi_saldiri=%s" % [el, str(named), _count_labels("ORMAN KOLU"), _count_scripts("siege_mark"), str(mgr.get("assault")) if mgr != null else "?"])
	_log("t%.1f hedef_kilidi=%s isaret=%s kuleden_yedigim=%.0f" % [el, str(_locks), str(_marks.keys()), float(player.get("match_damage_taken"))])


func _count_labels(text: String) -> int:
	var n: int = 0
	for node: Node in current_scene.find_children("*", "Control", true, false):
		var script: Script = node.get_script()
		if script != null and script.resource_path.ends_with("game_notice.gd"):
			n += 1 if str(node.get("title")).contains(text) else 0
	return n


func _count_scripts(part: String) -> int:
	var n: int = 0
	for node: Node in current_scene.find_children("*", "", true, false):
		var script: Script = node.get_script()
		n += 1 if script != null and script.resource_path.contains(part) else 0
	return n


func _kamp_loop(player: Node2D) -> void:
	_t0 = Time.get_ticks_msec()
	var did: Dictionary = {}
	var spawner: Node = current_scene.get_node_or_null("EnemySpawner")
	var seen: Dictionary = {}
	while true:
		paused = false
		var el: float = float(Time.get_ticks_msec() - _t0) / 1000.0
		if el >= 23.5:
			break
		player.set("max_health", 100000.0)
		player.set("health", 100000.0)
		for t in get_nodes_in_group("ally_towers"):
			var n: int = (t.get("_shots") as Array).size()
			if n > int(seen.get(t, 0)):
				_shots += n - int(seen.get(t, 0))
			seen[t] = n
		var war: Node = get_first_node_in_group("koridor_savasi")
		var foes: Array = _foes()
		for t in foes:
			var mark: Node = t.get("_mark")
			if mark != null and mark.call("is_live"):
				_marks["ben" if mark.call("is_mine") else "uzak"] = true
		if el > 2.2 and _role != "host" and not did.has("tavan") and not foes.is_empty():
			did["tavan"] = true
			foes[0].take_damage(1.0e9)
		if el > 3.0 and not did.has("tavansiz"):
			did["tavansiz"] = true
			for s_node: Node in foes + get_nodes_in_group("castle_core"):
				s_node.set("hit_cap_share", 0.0)
		for t in foes:
			var busy: bool = float(t.get("_pending")) >= 0.0
			if busy and not bool(t.get_meta("say", false)):
				_casts += 1
				_rows[t._lich.row] = true
			t.set_meta("say", busy)
		for b in get_nodes_in_group("enemy_projectiles"):
			if int(b.style) == 3 and not b.has_meta("say"):
				b.set_meta("say", true)
				_flames += 1
				var l: Variant = b.get("lock")
				var kim: String = "yok" if not is_instance_valid(l) else ("ben" if l.is_in_group("player") else ("uzak" if l.is_in_group("remote_players") else "asker"))
				_locks[kim] = int(_locks.get(kim, 0)) + 1
		if _role == "host":
			player.global_position = Vector2(1300, 1256)
			if el > 2.0 and not did.has("y"):
				did["y"] = true
				for k in 4:
					spawner.call("_spawn_regular_at", "slime1", Vector2(1470 + 20 * k, 1200), 1, 1, false)
			if el > 3.0 and not did.has("s"):
				did["s"] = true
				var rules: GDScript = load("res://scripts/kale_saldiri.gd")
				var house: Object = load("res://scripts/house_siege.gd").get("live")
				war.get("_assault_mgr").set("adapt", 1.3)
				war.call("_notice", "assault", 0, 0)
				spawner.call("_spawn_regular_at", "iskelet2", Vector2(1520, 1210), 1, 1, true)
				var sneak: Node = spawner.call("_spawn_regular_at", "gnoll1", house.call("ward_goal_point"), 3, 3, false)
				rules.call("assign_role", sneak, "gnoll1", true)
				house.call("adopt_raider", sneak)
				spawner.call("siege_announce", "orman_bati", PackedVector2Array([Vector2(1704, 624)]), PackedVector2Array(), 5.0)
			if el > 9.0 and not did.has("kol"):
				did["kol"] = true
				var mgr: Node = war.get("_assault_mgr")
				mgr.call("plan_column", int(mgr.get("_window")), 1)
				mgr.call("_warn_column", spawner)
				mgr.call("_queue_column", spawner, 2, 2)
				(mgr.get("plan") as Dictionary)["sent"] = true
				_log("kol_zorlandi sira=%d" % (mgr.get("column_queue") as Array).size())
			if el > 9.5 and not did.has("kol_yazi"):
				did["kol_yazi"] = true
				_log("t9.5 yazi_orman=%d isaret_fx=%d" % [_count_labels("ORMAN KOLU"), _count_scripts("siege_mark")])
			if el > 18.0 and not did.has("saat"):
				did["saat"] = true
				_gm.set("game_time", 150.0)
			if el > 20.0 and not did.has("yakala"):
				did["yakala"] = true
				for pid in _nm.call("game_ready_peers"):
					spawner.call("_on_peer_needs_game_catchup", int(pid))
				_log("yakalama_gonderildi")
			if el > 4.0 and not did.has("k0") and not foes.is_empty():
				did["k0"] = true
				foes[0].take_damage_host(foes[0].max_shield * 0.6)
			if el > 7.5 and not did.has("k1") and not foes.is_empty():
				did["k1"] = true
				foes[0].take_damage_host(1.0e9)
			if el > 13.0 and not did.has("k2") and not foes.is_empty():
				did["k2"] = true
				foes[0].take_damage_host(1.0e9)
			if el > 16.0 and not did.has("k3") and not foes.is_empty():
				did["k3"] = true
				foes[0].take_damage_host(1.0e9)
		else:
			player.global_position = Vector2(2100, 1180)
			if el > 9.5 and not did.has("kol_yazi"):
				did["kol_yazi"] = true
				_log("t9.5 yazi_orman=%d isaret_fx=%d" % [_count_labels("ORMAN KOLU"), _count_scripts("siege_mark")])
			if el > 19.3 and not did.has("bosalt"):
				did["bosalt"] = true
				var freed: int = 0
				for e: Node in get_nodes_in_group("enemies"):
					if e.has_meta("creature_id") and e.has_meta("network_enemy_id"):
						e.remove_from_group("enemies")
						e.remove_from_group("kale_sancak")
						e.call("dismiss_without_reward")
						e.queue_free()
						freed += 1
				var mgr: Node = war.get("_assault_mgr")
				mgr.set("adapt", 1.0)
				mgr.set("assault", false)
				_log("bosaltildi=%d" % freed)
			if el > 3.0 and not did.has("v") and foes.size() > 1:
				did["v"] = true
				foes[0].take_damage(9000.0)
				foes[1].take_damage(9000.0)
				get_first_node_in_group("castle_core").take_damage(9000.0)
			if el > 17.5 and not did.has("c") and get_first_node_in_group("castle_core") != null:
				did["c"] = true
				get_first_node_in_group("castle_core").take_damage(1.0e9)
		for s: float in TIMES:
			if el >= s and not did.has(s):
				did[s] = true
				_line(s, player)
		await process_frame
	await _wait(1.0)
