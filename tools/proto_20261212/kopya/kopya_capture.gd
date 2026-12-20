extends SceneTree

const OUT := "KC_OUT"
var _scene: Node2D
var _cam: Camera2D
var _player: Node2D
var _copies: Array = []


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false

	func take_damage(_a: float, _s: Variant = null) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _shot(tag: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var crop := Rect2i(int(w * 0.2), int(h * 0.15), int(w * 0.6), int(h * 0.7))
	img.get_region(crop).save_png(OS.get_environment(OUT) + "/" + tag + ".png")
	print("SHOT ", tag)


func _run() -> void:
	var copy_script: GDScript = load("res://scripts/mission_player_copy.gd")
	_scene = Node2D.new()
	root.add_child(_scene)
	current_scene = _scene
	var bg := ColorRect.new()
	bg.color = Color(0.36, 0.5, 0.3)
	bg.position = Vector2(-2000, -2000)
	bg.size = Vector2(4000, 4000)
	bg.z_index = -100
	_scene.add_child(bg)
	_cam = Camera2D.new()
	_cam.zoom = Vector2(3, 3)
	_scene.add_child(_cam)
	_player = FakePlayer.new()
	_player.add_to_group("player")
	_scene.add_child(_player)
	var marker := ColorRect.new()
	marker.color = Color(1, 1, 1, 0.8)
	marker.size = Vector2(10, 10)
	marker.position = Vector2(-5, -5)
	_player.add_child(marker)
	_player.global_position = Vector2(0, 0)
	var sets: Array = [["uzunkilic", "tabanca", "fire_staff"], ["yay", "topuz", "lightning_staff"]]
	var chars: Array = [1, 4]
	for i in range(sets.size()):
		var c: CharacterBody2D = copy_script.new()
		_scene.add_child(c)
		c.global_position = Vector2(-140 + 280 * i, -90)
		c.setup(1, i, chars[i], 100000.0, 0.0, 150.0, 5.0, true)
		c.set("source_player", null)
		c.set_weapon_keys(sets[i])
		_copies.append(c)
	_cam.global_position = Vector2(0, -50)
	await _frames(60)
	await _shot("a_yaklasiyor")
	await _frames(40)
	await _shot("b_savas_1")
	await _frames(25)
	await _shot("c_savas_2")
	await _frames(25)
	await _shot("d_savas_3")
	var c0: Node = _copies[0]
	var info: Array = []
	for c in _copies:
		var p: Node = c.get("_puppet")
		info.append([str(c.get("anim").animation), (p.get("_weapon_icons") as Array).size(), int(p.get_child_count())])
	print("INFO ", info)
	c0.call("_apply_hit", 100000.0)
	await _frames(20)
	await _shot("e_olum")
	print("DONE")
	quit()
