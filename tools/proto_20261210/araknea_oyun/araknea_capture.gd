extends SceneTree

## Araknea (madde 1147) GERÇEK Main'de: yaratığa tırmanma, sabitleme ölçümü (yaratık kaç px kaydı), kafaya oturma, kaka sahnesi.
## TRACE satırları log'a; kareler AK_CAP_DIR'e (pet çevresi kırpılmış, x3). Çalıştırma: araknea_capture.ps1 (gizli masaüstü).

const CROP := Vector2i(150, 120)

var _dir: String = OS.get_environment("AK_CAP_DIR")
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
	sub.save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(5).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_pet", "araknea")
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
	for d in [Vector2(0, 420), Vector2(420, 0), Vector2(-420, 0), Vector2(0, -420), Vector2(300, 300), Vector2(-300, 300)]:
		var ok: bool = true
		for ox in range(-160, 161, 40):
			for oy in range(-160, 161, 40):
				if gm.call("is_position_blocked_by_walls", home + d + Vector2(ox, oy)):
					ok = false
		if ok:
			_p.global_position = home + d
			print("TRACE acik_alan=%s" % str(d))
			break
	await _wait(0.6)
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	_p.set("max_health", 1.0e6)
	_p.set("health", 1.0e6)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.set("damage", 0.0)
		w.set_process(false)
		w.set_physics_process(false)
	for e in get_nodes_in_group("enemies"):
		e.call("take_damage", 1.0e9)
	await _wait(0.5)
	var pet: Node2D = _p.get_node_or_null("BasitEvcil")
	print("TRACE pet=%s golge=%s" % [pet != null, pet.get("shadow") != null if pet else false])
	await _snap("0_takip", _p.global_position + Vector2(0, -10))
	var roster: Array = sp.call("_spawnable_roster", 2)
	print("TRACE roster=%s" % str(roster))
	sp.call("debug_spawn_creature", roster[0], 2, 3, _p.global_position)
	await _wait(0.3)
	var k: int = 0
	for e in get_nodes_in_group("enemies"):
		e.set("max_health", 900.0)
		e.set("health", 900.0)
		e.call("teleport_to", _p.global_position + Vector2(70.0 + 40.0 * k, -30.0 + 30.0 * k))
		k += 1
	var act: RefCounted = pet.get("act")
	var t0: int = Time.get_ticks_msec()
	var latch_pos: Vector2 = Vector2.INF
	var max_drift: float = 0.0
	var snapped_eat: int = 0
	var snapped_poop: bool = false
	var poop_t: int = -1
	var last_state: int = -1
	while Time.get_ticks_msec() - t0 < 24000:
		paused = false
		await process_frame
		var st: int = int(act.get("state"))
		var tg: Node2D = act.get("target") as Node2D
		if st != last_state:
			print("TRACE t=%.2f durum=%d" % [(Time.get_ticks_msec() - t0) / 1000.0, st])
			last_state = st
			if st != 2:
				latch_pos = Vector2.INF
		if st == 2 and tg != null and is_instance_valid(tg):
			if not latch_pos.is_finite():
				latch_pos = tg.global_position
				print("TRACE yapisti %s elit=%s boss=%s" % [tg.name, tg.get("is_elite"), tg.get("is_boss")])
				for o in get_nodes_in_group("enemies"):
					if o != tg:
						o.call("take_damage", 1.0e9)
			var drift: float = tg.global_position.distance_to(latch_pos)
			max_drift = maxf(max_drift, drift)
			if snapped_eat < 2 and Time.get_ticks_msec() % 700 < 20:
				var fs: Node2D = tg.get("frame_sprite") as Node2D
				print("TRACE yeme kayma=%.1f stun=%s frozen=%s lift=%.1f pet=%s yaratik=%s sprite=%s can=%.0f" % [drift, tg.get("is_stunned"), tg.get("is_frozen"),
						float(pet.get("lift")), str(pet.global_position), str(tg.global_position), str(fs.global_position) if fs else "-", float(tg.get("health"))])
				await _snap("1_yeme_%d" % snapped_eat, tg.global_position + Vector2(0, -12))
				snapped_eat += 1
		if st == 4 and poop_t < 0:
			poop_t = Time.get_ticks_msec()
		if st == 4 and not snapped_poop and poop_t >= 0 and Time.get_ticks_msec() - poop_t > 380:
			await _snap("2_kaka_a", pet.global_position + Vector2(0, -8))
			await _wait(0.2)
			await _snap("2_kaka_b", pet.global_position + Vector2(0, -8))
			await _wait(0.3)
			await _snap("2_kaka_c", pet.global_position + Vector2(0, -8))
			snapped_poop = true
			print("TRACE kaka sayisi=%d" % get_nodes_in_group("araknea_poop").size())
		if snapped_poop and st == 3:
			await _wait(0.5)
			await _snap("3_sonra", pet.global_position + Vector2(0, -8))
			break
	print("TRACE en_cok_kayma=%.1f yenen=%d" % [max_drift, int(act.get("eaten"))])
	quit()
