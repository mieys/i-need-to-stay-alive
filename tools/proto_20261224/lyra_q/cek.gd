extends SceneTree

const CROP := Vector2i(520, 420)
const FRAMES := 32
const P := "res://tools/proto_20261224/lyra_q/"

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab(at: Vector2) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * at * (float(img.get_width()) / 1920.0)
	return img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	var id: int = 4
	gm.set("selected_char_id", id)
	gm.set("selected_character", int(chars.DEFS[id]["skill"]))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var main: Node2D = current_scene as Node2D
	main.set("_run_end_recorded", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.0)
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	main.get_node("EnemySpawner").process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("HUD") as CanvasLayer).visible = false
	_player = main.get_node("Player")
	_player.global_position += Vector2(-170.0, 100.0)
	await _wait(0.5)
	var anim: AnimatedSprite2D = _player.get("anim")
	print("KY kamera=", _player.get_viewport().get_camera_2d().zoom, " anim=", anim.scale, " offset=", anim.offset, " klip=", _player.call("_cast_anim_name"))
	for fam: String in OS.get_environment("LQ_FAMS").split(","):
		_player.set("buyucu_variation_set", 0)
		for step in 2:
			var face: String = "down" if step == 0 else "right"
			_player.set("facing", face)
			anim.play("idle_" + face)
			_clean()
			for i in 10:
				await process_frame
			_player.call("_play_cast_animation")
			if fam == "eski":
				_player.call("_skill_buyucu_switch_variation")
			else:
				_ours(fam, 1 - step)
			for f in FRAMES * 3:
				if f % 3 == 0:
					_clean()
					(await _grab(_player.global_position)).save_png(_dir.path_join("%s_%d_%02d.png" % [fam, step, f / 3]))
				await process_frame
			for i in 8:
				await process_frame
	print("KY bitti")
	quit()


func _clean() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for w in _player.get("owned_weapon_nodes"):
		if is_instance_valid(w):
			(w as Node2D).visible = false


func _ours(fam: String, target: int) -> void:
	_player.call("_spawn_floating_text", (_player.get("BUYUCU_VARIATION_NAMES") as Array)[0 if target == 0 else 2], Color(0.75, 0.45, 1.0))
	if fam == "k1":
		_held(target)
		return
	if fam == "d":
		var s: Sprite2D = load(P + "fx_parilti.gd").new()
		s.target_set = target
		_player.add_child(s)
		return
	var fx: GDScript = load("res://scripts/buyucu_fx.gd")
	for layer: String in ["back", "front"]:
		var path: String = ProjectSettings.globalize_path(P + "out/sheets/%s_%s_%d.png" % [fam, layer, target])
		var tex := ImageTexture.create_from_image(Image.load_from_file(path))
		var s := Sprite2D.new()
		var a: AnimatedSprite2D = _player.get("anim")
		s.texture = tex
		s.hframes = tex.get_width() / 64
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = a.position
		s.offset = a.offset
		s.scale = fx.call("_base_scale", _player, a)
		s.z_index = 0 if layer == "back" else 2
		_player.add_child(s)
		if layer == "back":
			_player.move_child(s, 0)
		_play(s)


func _play(s: Sprite2D) -> void:
	for i in s.hframes:
		s.frame = i
		for k in 3:
			await process_frame
	s.queue_free()


func _held(target: int) -> void:
	var a: AnimatedSprite2D = _player.get("anim")
	var tex := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(P + "out/sheets/k1_%d.png" % target)))
	var face: String = _player.get("facing")
	var row: int = ["down", "left", "right", "up"].find(face)
	var clip: String = "shrug_kitap%d_%s" % [target, face]
	if not a.sprite_frames.has_animation(clip):
		a.sprite_frames.add_animation(clip)
		a.sprite_frames.set_animation_loop(clip, false)
		a.sprite_frames.set_animation_speed(clip, 10.0)
		for i in 6:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 48, row * 48, 48, 48)
			a.sprite_frames.add_frame(clip, at)
	a.play(clip)
