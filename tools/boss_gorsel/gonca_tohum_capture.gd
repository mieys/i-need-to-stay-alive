extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	gm.selected_map = "bataklik_ada"
	var prof: Dictionary = (load("res://scripts/map_profiles.gd") as GDScript).get_profile("bataklik_ada")
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node = (load(str(prof["sahne"])) as PackedScene).instantiate()
	harita.name = "Harita"
	scene.add_child(harita)
	var fog: Sprite2D = (load("res://scripts/sinir_karartma.gd") as GDScript).create(prof)
	if fog != null:
		harita.add_child(fog)
	var sp: Node = (load("res://scripts/enemy_spawner.gd") as GDScript).new()
	sp.name = "EnemySpawner"
	scene.add_child(sp)
	sp.set("max_concurrent_enemies", 0)
	sp.set_process(false)
	sp.set_physics_process(false)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = prof["dogus"]
	player.set_physics_process(false)
	player.set("max_health", 1000000.0)
	player.set("health", 1000000.0)
	var safety: GDScript = load("res://scripts/island_safety.gd")
	var landings: PackedVector2Array = PackedVector2Array()
	safety.ensure()
	landings = safety.get("_landings")
	var bosses: Array = []
	for i in range(0, landings.size(), maxi(1, landings.size() / 20)):
		var p: Vector2 = sp._spawn_position_for("gonca1", landings[i], true)
		bosses.append([p, landings[i].distance_to(p), safety.can_land(p)])
	for b: Array in bosses:
		print("DOGUS ", b)
	var boss: Node2D = sp._spawn_creature("gonca1", sp._spawn_position_for("gonca1", player.global_position, true), 990001)
	boss.add_to_group("boss")
	sp._setup_boss_enemy(boss, "gonca1", 5, 1)
	boss.call("_init_abilities")
	print("BOSS ", boss.global_position, " oyuncu ", player.global_position)
	player.global_position = safety.nearest_landing(boss.global_position) if safety.nearest_landing(boss.global_position).distance_to(boss.global_position) > 90.0 else boss.global_position + Vector2(-130, 20)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = boss.global_position
	cam.make_current()
	var kit: Object = (boss.get("_abilities") as Object).get("_boss_kit")
	kit.set("_ring_cd", 999.0)
	kit.set("_migrate_cd", 999.0)
	kit.set("_seed_cd", 999.0)
	await _wait(1.0)
	kit.set("_seed_cd", 0.0)
	await _wait(1.0)
	await _snap("1_ucus")
	await _wait(0.75)
	await _snap("2_yerde")
	await _wait(0.95)
	await _snap("3_filiz")
	kit.set("_seed_cd", 999.0)
	await _wait(1.2)
	await _snap("4_buyudu")
	var s: Node2D = boss
	for k in 4:
		(kit.get_script() as GDScript).throw_seed(boss, boss.global_position + Vector2(0, -46), player.global_position + Vector2(-60 + k * 40, 70))
	await _wait(1.0)
	for c: Node in scene.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("gonca_seed.gd"):
			c.call("pop", false)
	await _wait(0.1)
	await _snap("5_ezildi")
	quit(0)
