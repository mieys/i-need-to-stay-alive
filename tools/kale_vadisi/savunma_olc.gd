extends SceneTree


var _gm: Node = null
var _nm: Node = null


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	_gm = root.get_node("GameManager")
	_nm = root.get_node("NetworkManager")
	_nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_map", "iki_ada")
	_gm.set("selected_char_id", 1)
	_gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	_gm.set("selected_start_weapon", "sword")
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	var players: int = maxi(int(OS.get_environment("SO_OYUNCU")), 1)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	if players > 1:
		var peers: Dictionary = {}
		for i in players:
			peers[i + 1] = true
		_nm.set("_game_peers", peers)
		_nm.set("is_host", true)
		_nm.set("is_multiplayer_active", true)
	await _wait(2.0)
	var house_node: Node = main.get_node_or_null("HouseInterior")
	if house_node and house_node.has_method("_do_exit_house"):
		house_node.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var p: Node2D = main.get_node("Player")
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	if OS.get_environment("SO_CAN") == "1":
		_dump_health(main, players)
		quit(0)
		return
	if OS.get_environment("SO_YOL") == "1":
		_dump_paths(main)
		quit(0)
		return
	var park := Vector2(1400, 700)
	Engine.time_scale = float(OS.get_environment("SO_HIZ")) if OS.get_environment("SO_HIZ") != "" else 4.0
	Engine.max_physics_steps_per_frame = 16
	var sec: float = float(OS.get_environment("SO_SN")) if OS.get_environment("SO_SN") != "" else 300.0
	var no_soldiers: bool = OS.get_environment("SO_ASKERSIZ") == "1"
	if OS.get_environment("SO_KADEME") != "":
		var jump: int = int(OS.get_environment("SO_KADEME"))
		_gm.set("game_time", float(jump - 1) * 180.0 + float(OS.get_environment("SO_BASLA")))
	var start: float = float(_gm.get("game_time"))
	var contact: float = -1.0
	var falls: Dictionary = {}
	var house_fall: float = -1.0
	var next_line: float = 0.0
	var peak: int = 0
	var meet_x: Array = []
	var wall0: int = Time.get_ticks_msec()
	var column: String = OS.get_environment("SO_KOL")
	var forced: bool = false
	var born: Dictionary = {}
	var came: Dictionary = {}
	if OS.get_environment("SO_KULE") != "":
		for t: Node in get_nodes_in_group("ally_towers"):
			while int(t.get("level")) < int(OS.get_environment("SO_KULE")):
				t.call("upgrade")
		print("SO kule_seviye ", get_nodes_in_group("ally_towers").map(func(t: Node) -> int: return int(t.get("level"))))
	var seen: Dictionary = {}
	var reached: Dictionary = {}
	var dead: Dictionary = {}
	var live: Dictionary = {}
	while float(_gm.get("game_time")) - start < sec and Time.get_ticks_msec() - wall0 < int(OS.get_environment("SO_DUVAR") if OS.get_environment("SO_DUVAR") != "" else "400") * 1000:
		paused = false
		p.global_position = park
		p.set("health", 100000.0)
		p.set("max_health", 100000.0)
		await process_frame
		var now: float = float(_gm.get("game_time")) - start
		if column != "":
			var spawner: Node = main.get_node("EnemySpawner")
			var mgr: Node = get_first_node_in_group("kale_saldiri")
			var tier_at: float = fposmod(float(spawner.call("_tier_time")), 180.0)
			if not forced and now >= 1.0 and mgr != null:
				forced = true
				mgr.call("plan_column", floori(float(spawner.call("_tier_time")) / 180.0), int(column))
				spawner.set("_spawn_timer", float(OS.get_environment("SO_DALGA")) - tier_at)
			if forced:
				for e: Node in get_nodes_in_group("enemies"):
					if e.get("is_dead") == true or not (e is Node2D) or e.is_in_group("guards"):
						continue
					var id: int = e.get_instance_id()
					if not born.has(id):
						born[id] = [tier_at, int(e.get_meta(&"lane", -1)), str(e.get_meta(&"kale_rol", ""))]
					if not came.has(id) and (e as Node2D).global_position.distance_to(Vector2(1776, 1180)) <= 200.0:
						came[id] = tier_at if tier_at >= float(born[id][0]) else tier_at + 180.0
		if OS.get_environment("SO_SAY") == "1":
			var front: Vector2 = Vector2(1776, 1180)
			for e: Node in get_nodes_in_group("enemies"):
				if not (e is Node2D) or e.is_in_group("guards") or e.is_in_group("forest_boss"):
					continue
				var id: int = e.get_instance_id()
				if e.get("is_dead") == true:
					continue
				if not seen.has(id):
					seen[id] = now
					live[id] = e
				if not reached.has(id) and (e as Node2D).global_position.distance_to(front) <= 200.0:
					reached[id] = now
			for id: int in live.keys():
				var e: Variant = live[id]
				if not is_instance_valid(e) or e.get("is_dead") == true:
					dead[id] = now
					live.erase(id)
		var army: Node = get_first_node_in_group("kale_ordu_mgr")
		if no_soldiers and army != null:
			army.set("lanes", [])
		var towers: Array = get_nodes_in_group("ally_towers")
		var hs: Node = get_first_node_in_group("base_march")
		var house: Object = load("res://scripts/house_siege.gd").get("live")
		if contact < 0.0:
			for t: Node in towers:
				if float(t.get("shield")) < float(t.call("max_shield")) - 0.5:
					contact = now
			if army != null:
				for u: Node2D in (army.get("units") as Dictionary).values():
					if is_instance_valid(u) and float(u.get("health")) < float(u.get("max_health")) - 0.5:
						contact = now
						meet_x.append(u.global_position.x)
						break
		for t: Node in towers:
			if t.get("is_dead") == true and not falls.has(int(t.get("index"))):
				falls[int(t.get("index"))] = now
		if house != null and house_fall < 0.0 and house.get("collapsed") == true:
			house_fall = now
			break
		if now >= next_line:
			next_line = now + 10.0
			var n: int = 0
			var roles: Dictionary = {}
			for e: Node in get_nodes_in_group("enemies"):
				if e.get("is_dead") == true or not (e is Node2D):
					continue
				n += 1
				var r: String = str(e.get_meta("kale_rol", "-"))
				roles[r] = int(roles.get(r, 0)) + 1
			peak = maxi(peak, n)
			var bins: Array = [0, 0, 0, 0, 0]
			for e: Node in get_nodes_in_group("enemies"):
				if e.get("is_dead") == true or not (e is Node2D) or e.is_in_group("guards"):
					continue
				var x: float = (e as Node2D).global_position.x
				bins[0 if x < 1200.0 else (1 if x < 1400.0 else (2 if x < 1800.0 else (3 if x < 2300.0 else 4)))] += 1
			print("SO   dagilim(ev/on-arka/orta/uzak)=%s baskinci=%d yuruyen=%d kovalayan=%d hedef=%s" % [str(bins), int(house.call("raider_count")) if house != null else -1,
					(hs.get("marchers") as Dictionary).size() if hs != null else -1, (hs.get("chasing") as Dictionary).size() if hs != null and hs.get("chasing") != null else -1,
					str(current_scene.get_node("EnemySpawner").call("_scaled_enemy_cap"))])
			if house != null and OS.get_environment("SO_EV") == "1":
				var done: int = 0
				var raid_done: int = 0
				var at_door: int = 0
				var door: Vector2 = house.call("door_goal_point")
				var ward: Vector2 = house.call("raid_goal_point")
				var blocked: int = 0
				var near_house: int = 0
				for e: Node in get_nodes_in_group("enemies"):
					if e.get("is_dead") == true or not (e is Node2D):
						continue
					done += 1 if e.has_meta(&"lane_done") else 0
					raid_done += 1 if e.has_meta(&"raid_done") else 0
					var q: Vector2 = (e as Node2D).global_position
					at_door += 1 if q.distance_to(door) < 24.0 else 0
					if q.distance_to(door) < 160.0:
						near_house += 1
						blocked += 1 if load("res://scripts/enemy_pathing.gd").call("line_blocked", q, ward) else 0
				var spots: Dictionary = {}
				for e: Node in get_nodes_in_group("enemies"):
					if e.get("is_dead") == true or not (e is Node2D):
						continue
					var q2: Vector2 = (e as Node2D).global_position
					if q2.x >= 1200.0:
						continue
					var cell := Vector2i((q2 / 64.0).floor()) * 64
					spots[cell] = int(spots.get(cell, 0)) + 1
				var cells: Array = spots.keys()
				cells.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return int(spots[x]) > int(spots[y]))
				var head: PackedStringArray = []
				for c: Vector2i in cells.slice(0, 5):
					head.append("%s:%d" % [str(c), int(spots[c])])
				print("SO   ev_yigin %s ev=%s" % [" ".join(head), str(Rect2i(house.get("house_rect")))])
				var ends: Array = []
				var at_end: int = 0
				var steps: Dictionary = {}
				if hs != null:
					for path: PackedVector2Array in hs.get("routes"):
						ends.append("%s/%d" % [str(Vector2i(path[path.size() - 1])), path.size()])
					for m: Dictionary in (hs.get("marchers") as Dictionary).values():
						if is_instance_valid(m["e"]):
							var path: PackedVector2Array = m["path"]
							var left: int = path.size() - int(m["i"])
							steps[left] = int(steps.get(left, 0)) + 1
							at_end += 1 if (m["e"] as Node2D).global_position.distance_to(path[path.size() - 1]) <= 44.0 else 0
				print("SO   yol_sonu %s sonda=%d kalan_nokta=%s" % [str(ends), at_end, str(steps)])
				print("SO   ev_durum kapali=%s lane_done=%d raid_done=%d kapida=%d yakin=%d hat_kapali=%d kapi=%s hedef=%s" % [str(house.call("sealed")), done, raid_done, at_door, near_house, blocked, str(Vector2i(door)), str(Vector2i(ward))])
			print("SO t=%.0f yaratik=%d roller=%s asker=%d kule=%s ev=%.0f/%.0f temas=%.1f" % [now, n, str(roles),
					int(army.call("alive_count")) if army != null else -1,
					str(towers.map(func(t): return roundf(float(t.get("health")) + float(t.get("shield"))))),
					float(house.get("hp")) if house != null else -1.0, float(house.get("shield")) if house != null else -1.0, contact])
	if column != "":
		var groups: Dictionary = {"orman": [], "yol_yogun": [], "yol_once": []}
		var spawned: Dictionary = {"orman": [], "yol_yogun": [], "yol_once": []}
		for id: int in born:
			var row: Array = born[id]
			var key: String = "orman" if int(row[1]) >= 2 else ("yol_yogun" if float(row[0]) >= float(OS.get_environment("SO_DALGA")) - 0.5 else "yol_once")
			if float(row[0]) < 121.5:
				continue
			(spawned[key] as Array).append(float(row[0]))
			if came.has(id):
				(groups[key] as Array).append(float(came[id]))
		for key: String in groups:
			var list: Array = groups[key]
			var made: Array = spawned[key]
			list.sort()
			made.sort()
			if list.is_empty() or made.is_empty():
				print("SO KOL %s dogan=%d varan=%d" % [key, made.size(), list.size()])
				continue
			print("SO KOL %s dogan=%d (%.1f-%.1f) varan=%d ilk=%.1f %%10=%.1f orta=%.1f %%90=%.1f son=%.1f" % [key, made.size(), made[0], made[made.size() - 1], list.size(), list[0],
					list[list.size() / 10], list[list.size() / 2], list[list.size() * 9 / 10], list[list.size() - 1]])
	if OS.get_environment("SO_SAY") == "1":
		for i in ceili(sec / 20.0):
			var from: float = 20.0 * float(i)
			var inside := func(v: float) -> bool: return v >= from and v < from + 20.0
			print("SO SAY %d-%d dogan=%d varan=%d olen=%d" % [int(from), int(from) + 20, seen.values().filter(inside).size(), reached.values().filter(inside).size(), dead.values().filter(inside).size()])
	var first_fall: float = INF
	for v: float in falls.values():
		first_fall = minf(first_fall, v)
	print("SO SONUC oyuncu=%d temas=%.1f ilk_kule=%.1f temastan_ilk_kule=%.1f kuleler=%s ev_yikildi=%.1f tepe_yaratik=%d bulusma=%s" % [players, contact,
			first_fall if first_fall < INF else -1.0, first_fall - contact if first_fall < INF and contact >= 0.0 else -1.0, str(falls), house_fall, peak, str(meet_x)])
	_nm.set("is_multiplayer_active", false)
	quit(0)


func _dump_health(main: Node, players: int) -> void:
	var spawner: Node = main.get_node("EnemySpawner")
	var waves: GDScript = load("res://scripts/castle_waves.gd")
	for tier in range(1, 11):
		var total: float = 0.0
		var n: int = 0
		var cells: Array = []
		var roster: Array = waves.call("roster", tier)
		for id: String in roster:
			var e: Node = spawner.call("_spawn_regular_at", id, Vector2(2400, 1160), tier, tier, false)
			var hp: float = float(e.get("max_health")) + float(e.get("item_shield_max"))
			total += hp
			n += 1
			cells.append("%s=%.0f/xp%.1f" % [id, hp, float(e.get("xp_value"))])
			e.call("dismiss_without_reward")
		print("SO CAN oyuncu=%d kademe=%d ortalama=%.0f dalga=%.0f yukpay=%.2f %s" % [players, tier, total / float(n), float(waves.call("road_total", tier, players)),
				float(waves.call("road_loot_share", tier, players)), " ".join(cells)])


func _dump_paths(main: Node) -> void:
	var rules: GDScript = load("res://scripts/kale_saldiri.gd")
	var meta: GDScript = load("res://scripts/kale_vadisi_meta.gd")
	var march: Node = get_first_node_in_group("base_march")
	var house: Object = load("res://scripts/house_siege.gd").get("live")
	var lanes: Array = load("res://scripts/map_profiles.gd").call("creature_lanes")
	var lair := PackedVector2Array(meta.get("BOSS_INI"))
	print("SO ev=", house.get("house_rect"), " kapi=", house.call("door_goal_point"), " yuruyus=", march != null)
	for entry: Dictionary in rules.get("COLUMN_ENTRIES"):
		var pts: Array = rules.call("column_waypoints", entry, lanes[0])
		var path: PackedVector2Array = march.call("lane_path", entry["at"], pts, house.call("door_goal_point"))
		var near: float = INF
		for i in range(1, path.size()):
			for k in int(path[i - 1].distance_to(path[i]) / 16.0) + 1:
				var q: Vector2 = path[i - 1].move_toward(path[i], 16.0 * float(k))
				for j in lair.size():
					near = minf(near, Geometry2D.get_closest_point_to_segment(q, lair[j], lair[(j + 1) % lair.size()]).distance_to(q))
		var length: float = 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		print("SO YOL %s yon=%s uzunluk=%.0f ine_uzaklik=%.0f temiz=%s noktalar=%s" % [entry["kind"], str(pts), length, near, str(rules.call("clear_of_lair", path)), str(Array(path).map(func(v: Vector2) -> Vector2i: return Vector2i(v)))])
