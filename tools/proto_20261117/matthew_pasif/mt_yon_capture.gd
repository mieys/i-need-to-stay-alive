extends SceneTree

## Matthew hayalet izi YÖN denetimi (madde 784, kullanıcı: "yukarı doğru yürüyünce hız izi arkasında görünmüyor"): oyun ölçeği (kök 0,5,
## kamera zoom 2), sırayla yukarı / aşağı / sola / sağa koşu, her yön +%15 (pasif tavanı) ve +%50 hızla. Kamera oyuncuyu izler.
## Koşturucu: mt_oyun_run.ps1 -Script mt_yon_capture.gd -OutName yon_kareler

const CROP := Vector2i(300, 300)
const ORIGIN := Vector2(3000, 3000)

var _dir: String = OS.get_environment("MT_CAP_DIR")
var _player: Node2D = null
var _trail: Node = null
var _cam: Camera2D = null
var _n: int = 0
var _frame: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _grab(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * _cam.global_position)
	var rect := Rect2i(Vector2i(int(c.x), int(c.y) - 20) - CROP / 2, CROP).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(rect).save_png(_dir.path_join("%s_%03d.png" % [tag, _n]))
	_n += 1


## Hareket her karede (gerçek süreye göre) - yakalama karesinde de durmaz (iz "durdu" sanmasın).
func _record(sec: float, v: Vector2, tag: String) -> void:
	var t0: int = Time.get_ticks_msec()
	var last: int = t0
	_n = 0
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var now: int = Time.get_ticks_msec()
		_player.global_position += v * float(now - last) / 1000.0
		_cam.global_position = _player.global_position
		_trail.set("level", 2)
		last = now
		_frame += 1
		if Time.get_ticks_msec() - t0 > int(sec * 1000.0) - 200 and _n == 0:
			await _grab(tag)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 3
	gm.selected_character = 43
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(108, 156, 74)
	bg.size = Vector2(20000, 20000)
	bg.position = Vector2(-6000, -6000)
	bg.z_index = -10
	scene.add_child(bg)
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
	_cam.make_current()
	_player.call("_process_matthew_lightning", 0.016)
	_trail = _player.get("_matthew_trail")
	var spr: AnimatedSprite2D = _player.get_node("AnimatedSprite2D")
	for cfg: Array in [["up", Vector2(0, -1)], ["down", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["right", Vector2(1, 0)]]:
		spr.play("run_" + str(cfg[0]))
		for m: float in [1.15, 1.5]:
			await _record(1.0, Vector2(cfg[1]) * 81.9 * m, "%s_%d" % [cfg[0], int(m * 100)])
	print("BITTI")
	quit()
