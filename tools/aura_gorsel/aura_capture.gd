extends SceneTree

const AuraScene := preload("res://scenes/fx_item_aura.tscn")
const PullScene := preload("res://scenes/fx_item_hale_pull.tscn")
const ENEMIES := [Vector2(-50.0, -22.0), Vector2(46.0, -30.0), Vector2(56.0, 26.0), Vector2(-36.0, 40.0)]
var _dir: String = OS.get_environment("AURA_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("aura_" + name + ".png"))
	print("SHOT ", name)


func _holder(world: Node2D, pos: Vector2) -> Node2D:
	var h := Node2D.new()
	h.scale = Vector2(0.5, 0.5)
	h.position = pos
	world.add_child(h)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load("res://assets/characters/elara_frames.tres")
	spr.scale = Vector2(1.212, 1.212)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(spr)
	spr.play(spr.sprite_frames.get_animation_names()[0])
	return h


func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var bg := ColorRect.new()
	bg.color = Color(0.38, 0.56, 0.3)
	bg.position = Vector2(-2000, -2000)
	bg.size = Vector2(4000, 4000)
	bg.z_index = -10
	world.add_child(bg)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	world.add_child(cam)
	cam.make_current()
	var a: Node2D = _holder(world, Vector2(-120, 0))
	var b_pos := Vector2(110, 0)
	for e in ENEMIES:
		var s := Sprite2D.new()
		s.texture = load("res://visuals/Yaratıklar/Tüm Yaratıklar/Ağaç Canavarı 1/PNG/Ent1/With_shadow/Ent1_Walk_with_shadow.png")
		s.hframes = 6
		s.vframes = 4
		s.scale = Vector2(0.67, 0.67)
		s.offset = Vector2(0, -13.8)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = b_pos + e
		world.add_child(s)
	var b: Node2D = _holder(world, b_pos)
	var ka: Node = AuraScene.instantiate()
	ka.set("kind", "kor")
	a.add_child(ka)
	await _wait(0.9)
	ka.call("refresh", 1.0)
	var targets: Array = []
	for e in ENEMIES:
		targets.append((e as Vector2) + Vector2(0, -12))
	var pull: Node = PullScene.instantiate()
	pull.set("targets", targets)
	b.add_child(pull)
	await _wait(0.08)
	await _shot("1")
	await _wait(0.12)
	await _shot("2")
	await _wait(0.25)
	await _shot("3")
	await _wait(0.3)
	await _shot("4")
	quit()
