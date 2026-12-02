extends SceneTree

## Assasin pasifi "Gölge Yankısı" (madde 770) GERÇEK ÇİZİCİDE doğrulaması: oyun ölçeği (kök 0,5, kamera zoom 2), bekleme -> tetik ->
## sağa koşu (kamera izler) -> durma. Her 2 karede bir ASA_CAP_DIR/p_###.png (oyuncu merkezli kırpım).
## Kullanım: Godot --path . -s tools/proto_20261116/assasin_pasif/asa_pasif_capture.gd (ASA_CAP_DIR ortam değişkeni) - gizli masaüstünde
## tools/fps_micro/hidden_launch.ps1 Invoke-GodotHidden ile.

const CROP := Vector2i(240, 200)
const ORIGIN := Vector2(3000, 3000)
const SPEED := 85.0

var _dir: String = OS.get_environment("ASA_CAP_DIR")
var _player: Node2D = null
var _cam: Camera2D = null
var _n: int = 0
var _frame: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _grab() -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * _player.global_position)
	var rect := Rect2i(Vector2i(int(c.x), int(c.y) - 20) - CROP / 2, CROP).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(rect).save_png(_dir.path_join("p_%03d.png" % _n))
	_n += 1


func _record(sec: float, vx: float) -> void:
	var t0: int = Time.get_ticks_msec()
	var last: int = t0
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var now: int = Time.get_ticks_msec()
		if vx != 0.0:
			_player.global_position.x += vx * float(now - last) / 1000.0
			_cam.global_position = _player.global_position
		last = now
		_frame += 1
		if _frame % 2 == 0:
			await _grab()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 5
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(108, 156, 74)
	bg.size = Vector2(8000, 8000)
	bg.position = Vector2(-1000, -1000)
	bg.z_index = -10
	scene.add_child(bg)
	## Kaydığı belli olsun diye zeminde koyu çizgiler
	for i in range(60):
		var r := ColorRect.new()
		r.color = Color8(92, 138, 62)
		r.size = Vector2(6, 6)
		r.position = ORIGIN + Vector2(-200 + i * 23, 40 + (i * 37) % 60 - 80)
		r.z_index = -9
		scene.add_child(r)
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	_player.scale = Vector2(0.5, 0.5)
	_player.z_index = 1
	scene.add_child(_player)
	_player.global_position = ORIGIN
	_player.set_physics_process(false)
	var own_cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if own_cam:
		own_cam.enabled = false
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2, 2)
	scene.add_child(_cam)
	_cam.global_position = ORIGIN
	_cam.make_current()
	var spr: AnimatedSprite2D = _player.get_node("AnimatedSprite2D")
	spr.play("idle_down")
	for _i in range(10):
		await process_frame
	_player.call("_assasin_passive_on_skill_used")
	await _record(0.9, 0.0)
	spr.play("run_right")
	await _record(1.3, SPEED)
	spr.play("idle_right")
	await _record(1.2, 0.0)
	print("BITTI kare=%d" % _n)
	quit()
