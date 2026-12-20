extends SceneTree

## Ev kalkani kirilma efekti (B Enerji Patlamasi) GERCEK Main'de: 2 vurus + kirilma. Kareler EVK_CAP_DIR'e.

const FPS := 16.0
const SECONDS := 2.0
const HITS: Array[float] = [0.1, 0.35]
const BREAK_AT := 0.55

var _dir: String = OS.get_environment("EVK_CAP_DIR")
var _dummies: Array[Node2D] = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(n: String, at: Vector2, world_size: Vector2) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var xf: Transform2D = root.get_final_transform() * root.get_canvas_transform()
	var c: Vector2 = xf * at
	var z: float = xf.get_scale().x
	var crop := Vector2i(int(world_size.x * z), int(world_size.y * z))
	var r := Rect2i(Vector2i(int(c.x), int(c.y)) - crop / 2, crop).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(r).save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(5).get("skill", 1))
	var map_id: String = OS.get_environment("EVK_MAP")
	gm.set("selected_map", map_id if map_id != "" else "dort_kose")
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	current_scene.set("_run_end_recorded", true)
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	var intro: Node = house.get_node_or_null("HouseIntro")
	house.call("_do_exit_house")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.5)
	var siege: Node = house.call("get_siege")
	siege.set_process(false)
	var ward: Node2D = house.call("get_ward")
	print("TRACE ward=%s center=%s r=%.1f rect=%s gorsel=%s" % [ward != null, ward.get("center"), float(ward.get("radius")), siege.get("house_rect"), siege.get("ward_rect")])
	var p: Node2D = current_scene.get_node("Player")
	p.set("max_health", 1.0e7)
	p.set("health", 1.0e7)
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.set("damage", 0.0)
		w.set_process(false)
		w.set_physics_process(false)
	var wc: Vector2 = ward.get("center")
	var wr: float = float(ward.get("radius"))
	p.global_position = wc + Vector2(34.0, 30.0)
	if p.has_method("reset_physics_interpolation"):
		p.call("reset_physics_interpolation")
	for e in get_nodes_in_group("enemies"):
		e.call("take_damage", 1.0e9)
	await _wait(1.0)
	var roster: Array = sp.call("_spawnable_roster", 2)
	sp.call("debug_spawn_creature", roster[0], 2, 3, wc + Vector2(0.0, 200.0))
	await _wait(0.3)
	var angles: Array[float] = [55.0, 100.0, 140.0]
	var es: Array = get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return is_instance_valid(e) and e.get("is_dead") != true)
	var world: Object = load("res://scripts/enemy_world/enemy_world_bridge.gd").call("fog_world", current_scene.get_tree())
	for i in mini(es.size(), angles.size()):
		var e: Node2D = es[i]
		e.set("max_health", 1.0e6)
		e.set("health", 1.0e6)
		var a: float = deg_to_rad(angles[i])
		var at: Vector2 = wc + Vector2(cos(a), sin(a) * 0.5) * (wr + 8.0)
		e.call("teleport_to", at)
		var slot: int = int(e.get("_ew_slot"))
		if world != null and slot >= 0:
			world.call("set_dormant", slot, true)
			world.call("set_goal", slot, at.x, at.y, 0.0)
		_dummies.append(e)
	await _wait(0.6)
	var view := Vector2(wr * 2.0 + 100.0, wr * 1.5 + 70.0)
	var look: Vector2 = wc + Vector2(0.0, -wr * 0.2)
	for st in 1:
		if siege.get("ward_down"):
			siege.call("_set_ward_down", false)
		ward.set("_alpha", 1.0)
		await _wait(0.5)
		var f_idle: int = 0
		var t_idle: int = Time.get_ticks_usec()
		while Time.get_ticks_usec() - t_idle < 600000:
			paused = false
			await process_frame
			f_idle += 1
		siege.call("_set_ward_down", true)
		var f_brk: int = 0
		var worst: int = 0
		var t_brk: int = Time.get_ticks_usec()
		var last: int = t_brk
		while ward.get("_break_t") > 0.0:
			paused = false
			await process_frame
			var now_us: int = Time.get_ticks_usec()
			worst = maxi(worst, now_us - last)
			last = now_us
			f_brk += 1
		var brk_s: float = float(Time.get_ticks_usec() - t_brk) / 1.0e6
		print("TRACE olcum stil=%d bosta_fps=%.1f kirilma_fps=%.1f en_kotu_kare_ms=%.1f" % [st, f_idle / 0.6, f_brk / brk_s, worst / 1000.0])
	ward.set_process(false)
	for st in 1:
		if siege.get("ward_down"):
			siege.call("_set_ward_down", false)
		ward.set("_alpha", 1.0)
		ward.set("_break_t", 0.0)
		ward.call("_process", 0.0)
		await _wait(0.5)
		var t0: int = Time.get_ticks_msec()
		var frame: int = 0
		var hit_i: int = 0
		var broke: bool = false
		while frame < int(SECONDS * FPS):
			var now: float = float(Time.get_ticks_msec() - t0) / 1000.0
			if hit_i < HITS.size() and now >= HITS[hit_i]:
				var src: Vector2 = _dummies[2 - hit_i].global_position if _dummies.size() >= 3 else wc + Vector2(0.0, wr * 0.5)
				ward.call("hit", ward.call("edge_hit_point", src))
				hit_i += 1
			if not broke and now >= BREAK_AT:
				broke = true
				siege.call("_set_ward_down", true)
			if now >= float(frame) / FPS:
				ward.call("_process", 1.0 / FPS)
				await _snap("s%d_f%02d" % [st, frame], look, view)
				frame += 1
			else:
				paused = false
				await process_frame
		print("TRACE stil=%d kare=%d" % [st, frame])
	quit()
