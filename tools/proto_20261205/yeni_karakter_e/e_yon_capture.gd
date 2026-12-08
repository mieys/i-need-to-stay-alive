extends SceneTree

## Pembe E (Süper Uçuş) 4 YÖN görsel kontrolü (madde 975, kullanıcı 2026-12-05 "test eder misin 4 direction"): gerçek player.tscn,
## karakter 16, E açık, gerçek çizici. Her yönde o yönde bir hedef yaratık; iki satır: A = yerinde süzülme (salvo atar),
## B = hedefin TERSİNE uçarken (yüz yine hedefe dönük kalmalı). Gizli masaüstünde koşar: e_yon_run.ps1. Çıktı E_YON_DIR/
## <yön>_<A|B>_<kare>.png (oyuncu çevresi kırpılmış) + log satırları (klip adı, facing); e_yon_sayfa.py tek sayfada birleştirir.

const DIRS := {"down": Vector2(0, 1), "up": Vector2(0, -1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}
const AWAY := {"down": "move_up", "up": "move_down", "left": "move_right", "right": "move_left"} ## hedefin tersi
const FRAMES := 8
const STEP := 0.15 ## 8 kare x 0,15 sn = fly_ döngüsü (6,667 fps)
const HOME := Vector2(3000.0, 3000.0)
const PEMBE := 16

var _dir: String = OS.get_environment("E_YON_DIR")
var _world: Node2D
var _player: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var cw: int = int(w * 0.24)
	var ch: int = int(h * 0.56)
	img.get_region(Rect2i(w / 2 - cw / 2, h / 2 - int(ch * 0.62), cw, ch)).save_png(_dir.path_join(name + ".png"))
	var a: AnimatedSprite2D = _player.get("anim")
	print("KARE %s klip=%s kare=%d facing=%s hiz=%.2f" % [name, str(a.animation), a.frame, str(_player.get("facing")), a.speed_scale])


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var nm: Node = root.get_node("NetworkManager")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", PEMBE)
	gm.set("selected_character", int(chars.DEFS[PEMBE]["skill"]))
	nm.set("is_multiplayer_active", false)
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	var bg := ColorRect.new() ## çimen zemin + seyrek nokta ızgarası (hareket görünsün)
	bg.color = Color(0.20, 0.36, 0.22)
	bg.position = HOME - Vector2(3000, 3000)
	bg.size = Vector2(6000, 6000)
	bg.z_index = -100
	_world.add_child(bg)
	for gx in range(-12, 13):
		for gy in range(-12, 13):
			var dot := ColorRect.new()
			dot.color = Color(0.16, 0.30, 0.18)
			dot.size = Vector2(3, 3)
			dot.position = HOME + Vector2(gx * 40, gy * 40)
			dot.z_index = -99
			_world.add_child(dot)
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	_world.add_child(_player)
	_player.global_position = HOME
	_player.set("item_shield_max", 100000.0)
	_player.set("item_shield_hp", 100000.0)
	_player.set("level", 20)
	await _wait(0.4)
	var cam: Camera2D = _player.get_node("Camera2D")
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2(2.0, 2.0)
	var enemy_scene: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn")
	for d: String in DIRS:
		_player.global_position = HOME
		_player.set("velocity", Vector2.ZERO)
		_player.set("facing", d)
		if _player.get("_pembe_e_active"):
			_player.call("_end_skill2_effects")
		_player.set("skill2_state", "ready")
		_player.call("_activate_skill2")
		var e: Node2D = enemy_scene.instantiate()
		_world.add_child(e)
		e.global_position = HOME + DIRS[d] * 90.0
		e.set("speed", 0.0)
		e.set("max_health", 9.0e6)
		e.set("health", 9.0e6)
		await _wait(0.6)
		for i in FRAMES:
			await _grab("%s_A_%d" % [d, i])
			await _wait(STEP)
		Input.action_press(AWAY[d])
		await _wait(0.2)
		for i in FRAMES:
			await _grab("%s_B_%d" % [d, i])
			await _wait(STEP)
		Input.action_release(AWAY[d])
		e.queue_free()
		await _wait(0.3)
	print("BITTI")
	quit()
