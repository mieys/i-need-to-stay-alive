extends SceneTree

## Matthew R ulti görünümü (madde 787): sarı gözler + şimşekli gövde, şarj (ult gücü) 0 / 0,35 / 0,7 / 1 - gerçek çizici, gerçek kalkan sahnesi.
## Koşturucu: mt_ulti_run.ps1 (gizli masaüstü). Çıktı: out/kareler/<yön>_<güç>_<n>.png (+ oyun ölçeği zoom 2: game_*.png)

const CROP := Vector2i(240, 240)
const ORIGIN := Vector2(3000, 3000)

var _dir: String = OS.get_environment("MT_CAP_DIR")
var _player: Node2D = null
var _cam: Camera2D = null


func _initialize() -> void:
	_run.call_deferred()


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * _cam.global_position)
	var rect := Rect2i(Vector2i(int(c.x), int(c.y)) - CROP / 2, CROP).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(rect).save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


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
	_player.set("damage_bonus", 100.0)
	var own_cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if own_cam:
		own_cam.enabled = false
	_cam = Camera2D.new()
	_cam.zoom = Vector2(4, 4)
	scene.add_child(_cam)
	_cam.global_position = ORIGIN + Vector2(0, -2)
	_cam.make_current()
	var spr: AnimatedSprite2D = _player.get_node("AnimatedSprite2D")
	_player.call("_skill_shield_dome")
	await _wait(1.0) ## çağırma şimşeği geçsin
	for cfg: Array in [["idle_down", "down"], ["run_right", "right"]]:
		spr.play(str(cfg[0]))
		for pw: float in [0.0, 0.35, 0.7, 1.0]:
			_player.set("_matthew_ult_charge", pw * 3.0) ## görünüm gücü pw (+%300 = tam plazma)
			_player.call("_matthew_update_glow")
			for i in range(3):
				await _wait(0.13)
				await _grab("%s_%03d_%d" % [cfg[1], int(pw * 100.0), i])
	## Oyun ölçeği (zoom 2), tam güç.
	_cam.zoom = Vector2(2, 2)
	spr.play("idle_down")
	for pw: float in [0.0, 1.0]:
		_player.set("_matthew_ult_charge", pw * 3.0) ## görünüm gücü pw (+%300 = tam plazma)
		_player.call("_matthew_update_glow")
		await _wait(0.2)
		await _grab("game_%03d" % int(pw * 100.0))
	print("BITTI")
	quit()
