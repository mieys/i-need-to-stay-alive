extends SceneTree
## Oakley E'nin (basılı tutma) GERÇEK oyundaki görüntüsü: player._activate_skill2 + gerçek sarmaşık / sargı / el öbeği. Koşu: oyun_cekim.ps1 (gizli masaüstü).


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAR_OUT") + "/" + nm + ".png")


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 2
	gm.selected_character = 2
	gm.invasion_pending = false
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	scene.add_child((load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate())
	var c: Vector2 = (load("res://scripts/map_profiles.gd") as GDScript).call("spawn_position")
	var cam := Camera2D.new()
	cam.zoom = Vector2(3, 3)
	scene.add_child(cam)
	cam.global_position = c + Vector2(50, 0)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = c
	for pcam in player.find_children("*", "Camera2D", true, false):
		(pcam as Camera2D).enabled = false
	cam.make_current()
	var ens: Array = []
	var spots: Array = [["goblin1", Vector2(110, 25)], ["goblin1", Vector2(150, -40)], ["slime1", Vector2(90, 70)], ["golem1", Vector2(190, 20)], ["gnoll1", Vector2(130, -90)], ["goblin1", Vector2(-90, 40)], ["gnoll1", Vector2(-120, -40)]]
	for s: Array in spots:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % s[0]) as PackedScene).instantiate()
		scene.add_child(e)
		e.z_index = 1
		e.global_position = c + (s[1] as Vector2)
		e.set("speed", 0.0)
		e.max_health = 600000.0
		e.health = 600000.0
		ens.append(e)
	await _frames(40)
	var dirs: Array = ["right", "left", "down", "up"]
	for k in dirs.size():
		var d: String = dirs[k]
		player.item_shield_max = 5000.0
		player.item_shield_hp = 5000.0
		player.max_health = 100000.0
		player.health = 100000.0
		player.skill2_state = "ready"
		Input.action_press("skill2")
		player._activate_skill2()
		player.facing = d
		await _wait(0.3)
		await _snap("%s_a" % d)
		await _wait(1.0)
		await _snap("%s_b" % d)
		if k == 0:
			for j in 4:
				await _wait(1.6)
				await _snap("%s_c%d" % [d, j])
			print("OLCUM surdu=", player.oakley_channeling(), " sarmasik=", get_nodes_in_group("oakley_vines").size(), " fps=", Engine.get_frames_per_second())
		Input.action_release("skill2")
		await _wait(0.2)
		await _snap("%s_d" % d)
		await _wait(0.8)
		print("OLCUM birakti ", d, " sarmasik=", get_nodes_in_group("oakley_vines").size(), " durum=", player.skill2_state, " anim=", player.anim.animation)
	quit()
