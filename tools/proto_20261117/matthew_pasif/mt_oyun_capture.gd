extends SceneTree

## Matthew hayalet izi + Q atıl-vur-dön (madde 781) GERÇEK ÇİZİCİDE: oyun ölçeği (kök 0,5, kamera zoom 2). Bekle -> tavan hızla sağa koşu
## (kamera izler) -> dur (yavaş giriş) -> Q (3 yaratık, atıl-vur-dön). Her 2 karede bir MT_CAP_DIR/p_###.png (oyuncu merkezli kırpım).
## Koşturucu: mt_oyun_run.ps1 (gizli masaüstü, APPDATA yalıtılır).

const CROP := Vector2i(400, 260)
const ORIGIN := Vector2(3000, 3000)
const SPEED := 81.9 * 1.15

var _dir: String = OS.get_environment("MT_CAP_DIR")
var _player: Node2D = null
var _trail: Node = null
var _cam: Camera2D = null
var _n: int = 0
var _frame: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _grab() -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * _cam.global_position)
	var rect := Rect2i(Vector2i(int(c.x), int(c.y) - 20) - CROP / 2, CROP).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(rect).save_png(_dir.path_join("p_%03d.png" % _n))
	_n += 1


func _record(sec: float, vx: float, follow: bool = true) -> void:
	var t0: int = Time.get_ticks_msec()
	var last: int = t0
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var now: int = Time.get_ticks_msec()
		if vx != 0.0:
			_player.global_position.x += vx * float(now - last) / 1000.0
		if follow:
			_cam.global_position = _player.global_position
		_trail.set("level", 2)
		_player.call("_matthew_update_glow") ## Q sarı parıltısı (fizik kapalı: elle)
		last = now
		_frame += 1
		if _frame % 2 == 0:
			await _grab()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 3
	gm.selected_character = int(root.get_node("Characters").get("DEFS")[3]["skill"]) if root.has_node("Characters") else 43
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(108, 156, 74)
	bg.size = Vector2(8000, 8000)
	bg.position = Vector2(-1000, -1000)
	bg.z_index = -10
	scene.add_child(bg)
	for i in range(80):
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
	_player.set("damage_bonus", 100.0)
	var own_cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if own_cam:
		own_cam.enabled = false
	_cam = Camera2D.new()
	_cam.zoom = Vector2(2, 2)
	scene.add_child(_cam)
	_cam.global_position = ORIGIN
	_cam.make_current()
	_player.call("_process_matthew_lightning", 0.016) ## iz düğümünü kurar
	_trail = _player.get("_matthew_trail")
	var spr: AnimatedSprite2D = _player.get_node("AnimatedSprite2D")
	spr.play("idle_right")
	for _i in range(10):
		await process_frame
	await _record(0.3, 0.0)
	spr.play("run_right")
	await _record(1.4, SPEED)
	spr.play("idle_right")
	await _record(1.0, 0.0)
	print("SHOT kosu+durma bitti kare=%d" % _n)
	## Q: üç yaratık, Matthew'in görüşünde
	var es: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene
	var here: Vector2 = _player.global_position
	for off: Vector2 in [Vector2(70, -25), Vector2(-60, 35), Vector2(30, 60)]:
		var e: Node2D = es.instantiate()
		scene.add_child(e)
		e.global_position = here + off
		e.set("speed", 0.0)
		e.set("max_health", 600000.0)
		e.set("health", 600000.0)
	await _record(0.3, 0.0, false)
	_player.call("_skill_matthew_lightning_strike")
	print("SHOT Q dashing=%s" % str(_player.call("is_matthew_q_dashing")))
	await _record(1.8, 0.0, false)
	print("BITTI kare=%d" % _n)
	quit()
