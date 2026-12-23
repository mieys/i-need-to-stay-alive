extends SceneTree
## Kale orman bossu: boyut + kozmik ışının katmanı + inden çekilince agro sürüyor mu.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/ucan_seytan_cek.gd -Out <klasör>

var _out: String = OS.get_environment("CAP_OUT")
var _p: Node2D = null
var _boss: Node2D = null


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		if is_instance_valid(_p):
			_p.set("health", float(_p.get("max_health")))
		await process_frame


func _shot(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("seytan_%s.png" % ad))


func _eff_z(n: Node) -> int:
	var z: int = 0
	var c: Node = n
	while c is CanvasItem:
		z += (c as CanvasItem).z_index
		if not (c as CanvasItem).z_as_relative:
			break
		c = c.get_parent()
	return z


func _above(n: Node, limit: int, seen: Dictionary) -> void:
	if n is CanvasLayer:
		return
	if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and _eff_z(n) > limit:
		var k: String = "%d %s %s" % [_eff_z(n), n.get_class(), str(n.get_path()).left(110)]
		seen[k] = true
	for c in n.get_children():
		_above(c, limit, seen)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	_p = main.get_node("Player")
	var sp: Node = main.get_node("EnemySpawner")
	var home: Vector2 = load("res://scripts/kale_vadisi_meta.gd").ORMAN_BOSS_ALANLARI[0]
	_p.global_position = home + Vector2(0, 120)
	await _wait(1.0)
	_boss = sp.call("_living_forest_boss")
	if _boss == null:
		_boss = sp.call("spawn_forest_boss")
	_boss.call("_init_abilities")
	await _wait(1.0)
	var kit: Object = (_boss.get("_abilities") as Object).get("_boss_kit")
	print("SEYTAN savasta=", kit.get("_engaged"), " konum=", _boss.global_position)
	kit.set("_fire_cd", 999.0)
	kit.set("_melee_cd", 999.0)
	kit.set("_beam_cd", 999.0)
	await _shot("1_boyut")
	kit.set("_beam_cd", 0.0)
	await _wait(2.0)
	for c in main.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).contains("cosmic_beam"):
			print("SEYTAN isin z=", _eff_z(c))
			var seen: Dictionary = {}
			_above(main, 9, seen)
			for k in seen:
				print("SEYTAN ustte ", k)
	for i in 6:
		await _shot("2_isin_%d" % i)
		await _wait(1.5)
	await _wait(1.0)
	kit.set("_beam_cd", 999.0)
	_boss.set("health", float(_boss.get("max_health")) * 0.6)
	for off: Vector2 in [Vector2(0, 440)]:
		_p.global_position = home + off
		await _wait(4.0)
		print("SEYTAN cekis ", off, " savasta=", kit.get("_engaged"), " can=%.2f" % (float(_boss.get("health")) / float(_boss.get("max_health"))), " boss=", _boss.global_position - home)
	await _shot("3_cekis")
	_p.global_position = home + Vector2(-1100, 600)
	await _wait(4.0)
	print("SEYTAN uzak 4sn savasta=", kit.get("_engaged"))
	await _wait(3.0)
	print("SEYTAN uzak 7sn savasta=", kit.get("_engaged"), " can=%.2f" % (float(_boss.get("health")) / float(_boss.get("max_health"))), " boss=", _boss.global_position - home)
	print("SEYTAN BITTI")
	quit(0)
