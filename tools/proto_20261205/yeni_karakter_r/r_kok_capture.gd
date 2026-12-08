extends SceneTree

## Freya R ışın kökü görsel kontrolü (2026-12-06): gerçek player.tscn, karakter 16, R `_activate_skill3` ile, gerçek çizici.
## 4 yönde ışın tam boydayken 2 kare. Oyuncu main.tscn gibi z 1 + ölçek 0,5 (yoksa ışın yukarı bakışta başın üstüne çıkar, kök bele düşer). Gizli masaüstünde: r_kok_run.ps1. Çıktı R_KOK_DIR/<yön>_<i>.png (göğüs çevresi kırpılmış).

const DIRS := ["up", "right", "down", "left"]
const HOME := Vector2(3000.0, 3000.0)
const PEMBE := 16

var _dir: String = OS.get_environment("R_KOK_DIR")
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
	img.get_region(Rect2i(w / 2 - 200, h / 2 - 190, 400, 260)).save_png(_dir.path_join(name + ".png"))
	var a: AnimatedSprite2D = _player.get("anim")
	var drv: Node = _player.get_node_or_null("PembeFxDriver")
	var br: Node2D = drv.get("beam_root") if drv != null else null
	print("KARE %s klip=%s r=%s drv_r_on=%s drv_r_t=%s beam_vis=%s z=%s pos=%s ang=%s" % [name, str(a.animation), str(_player.get("_pembe_r_active")), str(drv.get("_r_on")), str(drv.get("_r_t")), str(br.visible), str(br.z_index), str(br.global_position - _player.global_position), str(drv.get("_r_angle_shown"))])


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
	var bg := ColorRect.new()
	bg.color = Color(0.30, 0.50, 0.26)
	bg.position = HOME - Vector2(3000, 3000)
	bg.size = Vector2(6000, 6000)
	bg.z_index = -100
	_world.add_child(bg)
	for gx in range(-12, 13):
		for gy in range(-12, 13):
			var dot := ColorRect.new()
			dot.color = Color(0.24, 0.42, 0.20)
			dot.size = Vector2(3, 3)
			dot.position = HOME + Vector2(gx * 40, gy * 40)
			dot.z_index = -99
			_world.add_child(dot)
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	_player.z_index = 1
	_player.scale = Vector2(0.5, 0.5)
	_world.add_child(_player)
	_player.global_position = HOME
	_player.set("level", 20)
	_player.set("item_shield_max", 100000.0)
	_player.set("item_shield_hp", 100000.0)
	await _wait(0.4)
	var cam: Camera2D = _player.get_node("Camera2D")
	cam.position_smoothing_enabled = false
	for d: String in DIRS:
		_player.global_position = HOME
		_player.set("velocity", Vector2.ZERO)
		_player.set("facing", d)
		_player.set("skill3_state", "ready")
		_player.set("_skill3_cooldown", 0.0)
		_player.call("_activate_skill3")
		await _wait(1.0)
		await _grab("%s_0" % d)
		await _wait(0.27)
		await _grab("%s_1" % d)
		var t0: int = Time.get_ticks_msec()
		while bool(_player.get("_pembe_r_active")) and Time.get_ticks_msec() - t0 < 12000:
			await process_frame
		await _wait(0.8)
	print("BITTI")
	quit()
