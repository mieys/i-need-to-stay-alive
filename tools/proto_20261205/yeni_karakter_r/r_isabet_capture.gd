extends SceneTree

## Freya R isabet efekti görsel kontrolü (2026-12-06): gerçek player.tscn (main.tscn gibi z 1 + ölçek 0,5), karakter 16,
## R `_activate_skill3` ile sağa; ışının yoluna sabit yaratıklar. 2. tikin (1,1 sn) çevresinde art arda kareler.
## Gizli masaüstünde: r_isabet_run.ps1. Çıktı R_KOK_DIR/hit_<i>.png.

const HOME := Vector2(3000.0, 3000.0)
const PEMBE := 16
const SCENES := ["res://scenes/creatures/enemy_agac1.tscn"]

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
	img.get_region(Rect2i(w / 2 - 110, h / 2 - 130, 560, 200)).save_png(_dir.path_join(name + ".png"))
	var drv: Node = _player.get_node_or_null("PembeFxDriver")
	print("KARE %s r_t=%s zerre=%d hedef=%d" % [name, str(drv.get("_r_t")), (drv.get("_dis") as Array).size(), (drv.get("_dis_targets") as Array).size()])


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
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	_player.z_index = 1
	_player.scale = Vector2(0.5, 0.5)
	_world.add_child(_player)
	_player.global_position = HOME
	_player.set("level", 20)
	_player.set("item_shield_max", 100000.0)
	_player.set("item_shield_hp", 100000.0)
	await _wait(0.4)
	(_player.get_node("Camera2D") as Camera2D).position_smoothing_enabled = false
	var pm: GDScript = load("res://scripts/pembe_math.gd")
	var origin: Vector2 = HOME + pm.call("chest_offset", "right")
	var foes: Array = []
	for i in 6:
		var e: Node2D = (load(SCENES[i % SCENES.size()]) as PackedScene).instantiate()
		_world.add_child(e)
		e.global_position = origin + Vector2(70.0 + i * 38.0, [0.0, -9.0, 7.0, -4.0, 10.0, -11.0][i])
		e.set("speed", 0.0)
		e.set("max_health", 9.0e6)
		e.set("health", 9.0e6)
		foes.append(e)
	await _wait(0.5)
	_player.set("facing", "right")
	_player.set("skill3_state", "ready")
	_player.set("_skill3_cooldown", 0.0)
	_player.call("_activate_skill3")
	await _wait(1.03)
	for i in 14:
		await _grab("hit_%02d" % i)
		await _wait(0.03)
	print("BITTI")
	quit()
