extends SceneTree

## Savaş Kuşu (kelebek) lazeri + Metanet Kuşu (peri) parıltısı GERÇEK Main'de. KUS_PET = kelebek | peri, kareler KUS_CAP_DIR'e (x3).

const CROP := Vector2i(150, 120)

var _dir: String = OS.get_environment("KUS_CAP_DIR")
var _pet: String = OS.get_environment("KUS_PET")
var _p: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(n: String, at: Vector2) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * at)
	var r := Rect2i(Vector2i(int(c.x), int(c.y)) - CROP / 2, CROP).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var sub: Image = img.get_region(r)
	sub.resize(sub.get_width() * 3, sub.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sub.save_png(_dir.path_join(_pet + "_" + n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(5).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_pet", _pet)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	current_scene.set("_run_end_recorded", true)
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	if house:
		var intro: Node = house.get_node_or_null("HouseIntro")
		house.call("_do_exit_house")
		if intro and intro.has_method("_set_phase"):
			intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(2.5)
	_p = current_scene.get_node("Player")
	var home: Vector2 = _p.global_position
	for d in [Vector2(0, 420), Vector2(420, 0), Vector2(-420, 0), Vector2(0, -420)]:
		var ok: bool = true
		for ox in range(-160, 161, 40):
			for oy in range(-160, 161, 40):
				if gm.call("is_position_blocked_by_walls", home + d + Vector2(ox, oy)):
					ok = false
		if ok:
			_p.global_position = home + d
			break
	await _wait(0.6)
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.set("damage", 0.0)
		w.set_process(false)
		w.set_physics_process(false)
	for e in get_nodes_in_group("enemies"):
		e.call("take_damage", 1.0e9)
	await _wait(0.5)
	if _pet == "kelebek":
		var bird: Node2D = _p.get_node("KelebekRuhu")
		await _snap("0_bos", _p.global_position + Vector2(0, -14))
		var roster: Array = sp.call("_spawnable_roster", 2)
		sp.call("debug_spawn_creature", roster[0], 2, 3, _p.global_position)
		await _wait(0.3)
		var es: Array = get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return is_instance_valid(e) and e.get("is_dead") != true)
		print("TRACE yaratik=%d" % es.size())
		for i in es.size():
			es[i].set("max_health", 1.0e6)
			es[i].set("health", 1.0e6)
			es[i].call("teleport_to", _p.global_position + Vector2(-60.0 + 30.0 * i, 30.0))
		await _wait(0.2)
		for shot in 3:
			var tg: Array = es.filter(func(e: Node) -> bool: return is_instance_valid(e))
			if tg.is_empty():
				break
			bird.call("fire_at", tg[0])
			await process_frame
			await _snap("1_lazer_%d" % shot, _p.global_position + Vector2(-10, -4))
			await _wait(0.35)
	else:
		var bird: Node2D = _p.get_node("Peri")
		_p.set("max_health", 1000.0)
		_p.set("health", 400.0)
		bird.set("_cooldown", 0.0)
		await process_frame
		var t0: int = Time.get_ticks_msec()
		var times: Array = [0.15, 0.35, 0.5, 0.65, 0.8, 1.0]
		var k: int = 0
		while k < times.size() and Time.get_ticks_msec() - t0 < 4000:
			paused = false
			await process_frame
			if float(Time.get_ticks_msec() - t0) / 1000.0 >= float(times[k]):
				var gs: Node2D = bird.get("_glow")
				var bs: Node2D = bird.get("_sprite")
				print("TRACE k=%d glow_t=%.2f vis=%s sprite=%s glow=%s anim=%s/%s frame=%d/%d" % [k, float(bird.get("_glow_t")), gs.visible, str(bs.global_position), str(gs.global_position), bs.get("animation"), gs.get("animation"), int(bs.get("frame")), int(gs.get("frame"))])
				await _snap("%d_parilti" % k, _p.global_position + Vector2(0, -14))
				k += 1
		print("TRACE can=%.0f" % float(_p.get("health")))
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.call("take_damage", 1.0e9)
	await _wait(1.0)
	_p.set("health", float(_p.get("max_health")))
	var pet: Node2D = _p.get_node("KelebekRuhu" if _pet == "kelebek" else "Peri")
	var bp: RefCounted = pet.get("_perch")
	bp.set("calm", 99.0)
	bp.set("state", 1)
	bp.set("sit_left", 60.0)
	await _wait(0.12)
	await _snap("2_tunek_gidis", _p.global_position + Vector2(0, -14))
	await _wait(1.4)
	print("TRACE tunek durum=%d anim=%s" % [int(bp.get("state")), pet.get("_sprite").get("animation")])
	await _snap("3_tunek", _p.global_position + Vector2(0, -14))
	await _wait(0.8)
	await _snap("4_tunek_b", _p.global_position + Vector2(0, -14))
	bp.set("state", 0)
	bp.set("rest", 999.0)
	await _wait(1.0)
	for leg in [[Vector2(0, 1), "5_asagi_yuru"], [Vector2(0, -1), "6_yukari_yuru"]]:
		var t1: int = Time.get_ticks_msec()
		var last: int = t1
		while Time.get_ticks_msec() - t1 < 900:
			paused = false
			await process_frame
			var now: int = Time.get_ticks_msec()
			_p.global_position += (leg[0] as Vector2) * 82.0 * float(now - last) / 1000.0
			last = now
		var prx: Node2D = pet.get("_sprite").get_parent()
		print("TRACE %s kus_y=%.1f oyuncu_y=%.1f vekil_z=%d vekil_idx=%d oyuncu_idx=%d" % [leg[1], pet.global_position.y, _p.global_position.y, prx.z_index, prx.get_index(), _p.get_index()])
		await _snap(leg[1], _p.global_position + Vector2(0, -14))
	await _wait(1.0)
	for cs in [["7_govde_onu", Vector2(4, -6)], ["8_sac_arkasi", Vector2(4, -30)]]:
		pet.global_position = _p.global_position + (cs[1] as Vector2)
		pet.set("_vel", Vector2.ZERO)
		for f in 4:
			paused = false
			await process_frame
		var prx2: Node2D = pet.get("_sprite").get_parent()
		print("TRACE %s vekil_z=%d oyuncu_z=%d" % [cs[0], prx2.z_index, _p.z_index])
		await _snap(cs[0], _p.global_position + Vector2(0, -14))
	quit()
