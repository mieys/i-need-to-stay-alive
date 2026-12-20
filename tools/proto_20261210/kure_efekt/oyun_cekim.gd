extends SceneTree
## Mavi Küre oyun içi çekimi (madde 1136): gerçek oyuncu + uzak kukla elinde küre (boyut karşılaştırması için Ateş Asası ve
## Uzunkılıç da), boştaki parıltı, düşmana yıldız mermisi, kalkan sarmalı. Çıktı BC_CAP_DIR/*.png; oyun_cekim.ps1 koşar.


var _dir: String = OS.get_environment("BC_CAP_DIR")


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	func take_damage(_a: float, _c: bool = false, _p: float = 0.0, _ar: bool = false) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(104, 142, 66)
	bg.size = Vector2(8000, 8000)
	bg.z_index = -10
	scene.add_child(bg)
	var bgt := Sprite2D.new()
	bgt.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/dort_kose/out/tur/dogus_disarida.png")).get_region(Rect2i(545, 222, 300, 150)))
	bgt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bgt.z_index = -9
	bgt.global_position = Vector2(3060, 3000)
	scene.add_child(bgt)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	scene.add_child(player)
	player.global_position = Vector2(3000, 3000)
	player.set_physics_process(false)
	var keys: Array = ["yinyang", "fire_staff", "uzunkilic"]
	for w: Variant in player.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	player.owned_weapon_nodes.clear()
	gm.owned_weapons = []
	for k: String in keys:
		gm.owned_weapons.append({"key": k, "level": 1})
		player.call("buy_weapon_copy", k, 1)
	player.set("item_shield_max", 100.0)
	player.set("item_shield_hp", 20.0)
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	puppet.scale = Vector2(0.5, 0.5)
	scene.add_child(puppet)
	puppet.call("setup", 78, 5, "Dost")
	puppet.call("snap_to_network_position", Vector2(3075, 3030))
	puppet.call("update_weapon_visuals", ["yinyang", "fire_staff"])
	var cam := Camera2D.new()
	cam.zoom = Vector2(4, 4)
	scene.add_child(cam)
	cam.global_position = Vector2(3040, 2995)
	cam.make_current()
	await _wait(1.6)
	for c: Node in scene.get_children():
		if c.is_in_group(&"yinyang_kure_fx"):
			print("KURE orb=", c.call("orb_global"), " alfa=", c.get("_dim"))
	await _snap("a_bosta_1")
	await _wait(0.65)
	await _snap("a_bosta_2")
	## Atış yaklaşması (yerel _do_recoil + uzak kukla fire anim) - sağ üste doğru; dinlenme ve tepe karesi.
	var w0: Node2D = player.owned_weapon_nodes[0]
	var icon0: Node2D = w0.get("icon_sprite")
	var rest: Vector2 = icon0.global_position
	var picons: Array = puppet.get("_weapon_icons")
	var picon: Node2D = picons[0]
	var prest: Vector2 = picon.position
	print("KUKLA anahtar=", puppet.get("_weapon_keys"), " poz=", prest, " gorunur=", picon.visible, " gpoz=", picon.global_position)
	w0.call("_do_recoil", Vector2(1, -0.4))
	puppet.call("_animate_weapon_fire", 0, Vector2(1, -0.4), false, 150.0)
	await _wait(0.13)
	print("YAKLASMA yerel=", icon0.global_position - rest, " uzak=", picon.position - prest)
	await _snap("a_yaklasma_tepe")
	await _wait(0.4)
	print("YAKLASMA geri=", icon0.global_position - rest)
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	scene.add_child(e)
	e.global_position = Vector2(3125, 2975)
	var w: Node = player.owned_weapon_nodes[0]
	var proj: Node = (load("res://scenes/yinyang_projectile.tscn") as PackedScene).instantiate()
	scene.add_child(proj)
	proj.global_position = w.global_position
	proj.direction = (e.global_position - w.global_position).normalized()
	proj.damage = 1.0
	proj.source_weapon = w
	proj.set("player_node", player)
	proj.call("yy_setup", e, player)
	for n in 5:
		await _wait(0.13)
		await _snap("b_atis_%d" % n)
	await _wait(0.5)
	await _snap("c_sonra")
	quit(0)
