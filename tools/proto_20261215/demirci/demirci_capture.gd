extends SceneTree

## Demirci (karakter 17) gorsel kontrolu: gercek player.tscn + gercek cizici. Kareler: bekleme, Q kukreme, E Kor Ocagi (yaratiklarla),
## R Tavlanmis Celik. Gizli masaustunde: demirci_run.ps1. Cikti DMC_DIR/<ad>.png (oyuncu cevresi kirpilmis).

const HOME := Vector2(3000.0, 3000.0)
const DEMIRCI := 17

var _dir: String = OS.get_environment("DMC_DIR")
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
	var cw: int = int(w * 0.42)
	var ch: int = int(h * 0.7)
	img.get_region(Rect2i(w / 2 - cw / 2, h / 2 - int(ch * 0.55), cw, ch)).save_png(_dir.path_join(name + ".png"))
	var a: AnimatedSprite2D = _player.get("anim")
	print("KARE %s klip=%s kare=%d can=%.0f/%.0f" % [name, str(a.animation), a.frame, float(_player.get("health")), float(_player.get("max_health"))])


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var nm: Node = root.get_node("NetworkManager")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", DEMIRCI)
	gm.set("selected_character", int(chars.DEFS[DEMIRCI]["skill"]))
	nm.set("is_multiplayer_active", false)
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	var bg := ColorRect.new()
	bg.color = Color(0.20, 0.36, 0.22)
	bg.position = HOME - Vector2(3000, 3000)
	bg.size = Vector2(6000, 6000)
	bg.z_index = -100
	_world.add_child(bg)
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	_world.add_child(_player)
	_player.global_position = HOME
	_player.set("item_shield_max", 100000.0)
	_player.set("item_shield_hp", 100000.0)
	_player.set("level", 20)
	_player.set("facing", "down")
	await _wait(0.5)
	var cam: Camera2D = _player.get_node("Camera2D")
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2(2.0, 2.0)
	await _grab("1_bekleme")
	var enemy_scene: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn")
	for off: Vector2 in [Vector2(58, -15), Vector2(-62, 24), Vector2(15, 66)]:
		var e: Node2D = enemy_scene.instantiate()
		_world.add_child(e)
		e.global_position = HOME + off
		e.set("speed", 0.0)
		e.set("max_health", 9.0e6)
		e.set("health", 9.0e6)
	await _wait(0.3)
	_player.call("_activate_skill")
	await _wait(0.2)
	await _grab("2_q_kukreme")
	_player.set("health", float(_player.get("max_health")))
	for i in 4:
		_player.call("take_damage", 12.0, null)
		await _wait(0.2)
	await _grab("3_q_birikim")
	_player.set("_toggle_opened_msec", {})
	_player.call("_cancel_active_skill_early")
	await _wait(0.1)
	await _grab("4_q_patlama")
	await _wait(0.2)
	await _grab("4b_q_patlama")
	await _wait(1.2)
	_player.call("_dmc_toggle_e")
	await _wait(0.15)
	await _grab("5_e_vurus")
	await _wait(1.6)
	await _grab("6_e_aura")
	_player.call("_activate_skill3")
	await _wait(0.3)
	await _grab("7_r_guc")
	await _wait(0.9)
	await _grab("8_r_aktif")
	print("BITTI")
	quit()
