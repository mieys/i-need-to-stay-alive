extends SceneTree

const WANT := [28, 110, 69, 111, 187, 29]
const KINDS := ["blast", "blasts", "nova", "cascade", "cone_blast", "stun_area", "bomb", "fireball", "boom", "fireworks", "domino", "fling", "embers", "shards", "thunder", "light", "behind", "discord", "drop"]
const TIMES := [0.05, 0.11, 0.18, 0.28]

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _find(v: Variant) -> Dictionary:
	if v is Dictionary:
		if KINDS.has(str(v.get("k", ""))):
			return v
		for k in v:
			var f: Dictionary = _find(v[k])
			if not f.is_empty():
				return f
	elif v is Array:
		for x in v:
			var f2: Dictionary = _find(x)
			if not f2.is_empty():
				return f2
	return {}


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("HUDY_DIR")
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(3.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("house_intro.gd"):
			n.set_process(false)
	await _wait(2.0)
	var sp: Node = main.get_node_or_null("EnemySpawner")
	if sp:
		sp.set("_spawn_timer", 1.0e9)
		sp.set_process(false)
	for c in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var p: Node2D = get_first_node_in_group("player")
	p.set("max_health", 100000.0)
	p.set("health", 100000.0)
	var gm2: Node = root.get_node("GameManager")
	var best: Vector2 = p.global_position
	var low: int = 999
	for gx in range(-6, 7):
		for gy in range(-6, 7):
			var off := Vector2(gx, gy) * 110.0
			if off.length() < 400.0:
				continue
			var bad: int = 0
			for k in 12:
				for rr in [0.0, 50.0, 100.0]:
					if gm2.call("is_position_blocked_by_walls", p.global_position + off + Vector2.from_angle(TAU * float(k) / 12.0) * rr):
						bad += 4 if rr < 1.0 else 1
			if bad < low:
				low = bad
				best = p.global_position + off
	print("POS %s -> %s" % [p.global_position, best])
	p.global_position = best
	await _wait(1.5)
	var combos: GDScript = load("res://scripts/weapon_combos.gd")
	var rt: GDScript = load("res://scripts/weapon_combo_runtime.gd")
	var ed: GDScript = load("res://scripts/enchant_defs.gd")
	var want: Array = WANT
	if OS.get_environment("KOMBO_LISTE") != "":
		want = Array(OS.get_environment("KOMBO_LISTE").split(",")).map(func(x: String) -> int: return int(x))
	for n in want:
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		for w in p.owned_weapon_nodes.duplicate():
			if is_instance_valid(w):
				w.queue_free()
		p.owned_weapon_nodes.clear()
		var row: Dictionary = combos.call("row", n)
		var list: Array = [ed.call("new_weapon_entry", str(row["a"]), 1, 0), ed.call("new_weapon_entry", str(row["b"]), 1, 0)]
		gm.set("owned_weapons", list)
		for k in [row["a"], row["b"]]:
			p.call("buy_weapon_copy", str(k), 1)
		await _wait(0.7)
		var beh: Dictionary = {}
		for w in p.owned_weapon_nodes:
			beh[str(w.get_meta("shop_key"))] = w.get("enchant_behavior")
			w.set_process(false)
			w.set_physics_process(false)
		print("ACT %d %s" % [n, beh[row["a"]].call("can_act")])
		var es: Array = []
		for off in [Vector2(62, 4), Vector2(100, -22), Vector2(110, 30), Vector2(145, 5), Vector2(-80, 20), Vector2(-60, -50), Vector2(20, 80), Vector2(10, -85)]:
			var e: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
			main.add_child(e)
			e.global_position = p.global_position + off
			e.set("speed", 0.0)
			e.set("max_health", 90000.0)
			e.set("health", 90000.0)
			es.append(e)
		await _wait(0.25)
		var t: Node2D = es[0]
		var ctx: Dictionary = {"t": t, "pos": t.global_position, "victims": es.slice(0, 4), "dir": Vector2.RIGHT, "dmg": 10.0, "end": es[3].global_position,
			"rcp": p, "amount": 5.0, "on": true}
		beh[row["a"]].call("el", t, "poison", beh[row["a"]].call("elem", {"dps": 1.0, "cap": 1.0, "dur": 9.0, "stacks": 1}))
		var act: Dictionary = _find(combos.call("spec", n))
		var lvl: int = int(OS.get_environment("KOMBO_SEV")) if OS.get_environment("KOMBO_SEV") != "" else 1
		var cir := Line2D.new()
		cir.width = 1.0
		cir.default_color = Color(1, 1, 1, 0.5)
		cir.z_index = 100
		var rr: float = load("res://scripts/combo_boom.gd").call("area_r", float(act.get("r", 40.0)) * (1.0 + 0.5 * (lvl - 1)))
		for q in 41:
			cir.add_point(Vector2.from_angle(TAU * q / 40.0) * rr)
		main.add_child(cir)
		cir.global_position = p.global_position if str(act.get("at", "")) == "self" else t.global_position
		var bb: Node = beh[row["a"]]
		var st: RefCounted = rt.call("state", bb)
		print("ACT %d %s %s r=%.0f" % [n, row["name"], act.get("k", "-"), rr])
		if ["fireball", "boom"].has(str(act.get("k", ""))):
			rt.call("_shot_hit", bb, st, n, lvl, act, t, ctx, Time.get_ticks_msec())
		else:
			rt.call("_act_one", bb, st, n, lvl, act, ctx, Time.get_ticks_msec())
		if str(act.get("k", "")) == "bomb":
			await create_timer(1.0).timeout
		var start: int = Time.get_ticks_msec()
		var strip := Image.create(4 * 400, 300, false, Image.FORMAT_RGBA8)
		var i: int = 0
		for tm in TIMES:
			while Time.get_ticks_msec() - start < int(float(tm) * 1000.0):
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var c: Vector2 = root.get_canvas_transform() * p.global_position * (Vector2(img.get_size()) / root.get_visible_rect().size)
			var cut: Image = img.get_region(Rect2i(Vector2i(c) - Vector2i(400, 300), Vector2i(800, 600)).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
			cut.resize(400, 300, Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(cut, Rect2i(0, 0, 400, 300), Vector2i(i * 400, 0))
			i += 1
		strip.save_png(_dir.path_join("k%03d.png" % n))
		print("SHOT %d" % n)
		cir.queue_free()
		await _wait(0.5)
	quit(0)
