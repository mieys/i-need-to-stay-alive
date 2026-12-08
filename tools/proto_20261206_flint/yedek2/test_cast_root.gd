extends Node

## YETENEK DURUŞU + ELDEN ÇIKIŞ (madde 976, 2026-12-05). Kullanıcı: "yerinde durup büyü yaptığı sihirli atışları ellerinden
## çıkarması gerekiyor", "kısa süreliğine sabit durmalı", "fırlatacağı yöne doğru dönüp". player.gd _begin_cast_root /
## _cast_hand_pos + CharAnim.HAND_ART_PX / facing_of; Oakley sarmaşığı oakley_vine.gd set_launch.
## Klip eşlemesi (kullanıcı onayı): shrug_ = Lyra E-1, Morgana Q/E/R, Oakley sarmaşık, Damian Q; pickup_ = Flint bombası, Ulric
## totemleri, Oakley R; throw_ = Hazel iksiri.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const CharAnim := preload("res://scripts/char_anim.gd")
const VineScript: GDScript = preload("res://scripts/oakley_vine.gd")
const VIS_META := preload("res://scripts/vision_fog.gd").VIS_META

const OAKLEY := 2
const FLINT := 9
const ULRIC := 12
const DAMIAN := 13

var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_scene: Node = null


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var damage: float = 0.0

	func take_damage(amount: float, _c: bool = false, _s: float = 0.0, _a: bool = false) -> void:
		damage += amount

	func apply_root(_duration: float, _style: int = 0) -> void:
		pass


func _make_player(roster_id: int) -> Node:
	if get_tree().current_scene != self:
		_prev_scene = get_tree().current_scene
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = roster_id
	GameManager.selected_character = int(Characters.DEFS[roster_id]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	return p


func _fake_enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	e.set_meta(VIS_META, 1.0)
	return e


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for c in get_children():
		if is_instance_valid(c):
			c.free()
	if _prev_scene != null:
		get_tree().current_scene = _prev_scene
		_prev_scene = null


func test_facing_and_hand_side_helpers() -> void:
	assert(CharAnim.facing_of(Vector2(10, 3)) == "right" and CharAnim.facing_of(Vector2(-10, 3)) == "left")
	assert(CharAnim.facing_of(Vector2(2, 9)) == "down" and CharAnim.facing_of(Vector2(2, -9)) == "up")
	## Aşağı/yukarı bakarken hedefin olduğu yandaki el; yana bakarken öndeki el.
	assert(CharAnim.hand_art_px("down", -5.0).x < 24.0 and CharAnim.hand_art_px("down", 5.0).x > 24.0)
	assert(CharAnim.hand_art_px("right", -50.0).x > 24.0 and CharAnim.hand_art_px("left", 50.0).x < 24.0)
	assert(CharAnim.is_action_anim("pickup_down") and CharAnim.is_action_anim("throw_left"), "yürüme bu klipleri ezmemeli")


func test_clips_exist_on_the_characters_that_use_them() -> void:
	var cadi: SpriteFrames = load("res://assets/characters/cadi_frames.tres")
	for d in CharAnim.DIRECTIONS:
		assert(cadi.has_animation("throw_" + d), "Hazel throw_%s (kol savurma) klibi" % d)
		assert(cadi.get_frame_count("throw_" + d) == 4 and not cadi.get_animation_loop("throw_" + d), "throw_ 4 kare, tek seferlik")
	for f in ["korsan", "shaman", "melek", "oyku", "necromancer", "buyucu", "vampir"]:
		var sf: SpriteFrames = load("res://assets/characters/%s_frames.tres" % f)
		for d in CharAnim.DIRECTIONS:
			assert(sf.has_animation("pickup_" + d) and sf.has_animation("shrug_" + d), "%s: pickup_/shrug_ %s" % [f, d])


func test_flint_bomb_bends_down_and_roots() -> void:
	var p: Node = _make_player(FLINT)
	p.velocity = Vector2(80.0, 0.0)
	p._korsan_try_place_bomb()
	assert(p.is_cast_rooted(), "bomba koyarken kısa süre sabit")
	assert(p.velocity == Vector2.ZERO)
	assert(str(p.anim.animation).begins_with("pickup_"), "yere eğilerek koyar: %s" % p.anim.animation)
	_cleanup()


func test_ulric_totem_bends_down_and_roots() -> void:
	var p: Node = _make_player(ULRIC)
	p._skill_shaman_shield_totem()
	assert(p.is_cast_rooted(), "totem koyarken sabit")
	assert(str(p.anim.animation).begins_with("pickup_"), "totemi yere eğilip koyar: %s" % p.anim.animation)
	_cleanup()


func test_damian_drain_faces_targets_and_roots() -> void:
	var p: Node = _make_player(DAMIAN)
	p.facing = "right"
	_fake_enemy(p.global_position + Vector2(-60.0, 10.0))
	p._skill_vampir_blood_drain()
	assert(p.is_cast_rooted(), "kan emerken kısa süre sabit")
	assert(p.facing == "left", "emilen yaratığa döner: %s" % p.facing)
	assert(CharAnim.is_cast_anim(str(p.anim.animation)), "yetenek pozu: %s" % p.anim.animation)
	_cleanup()


func test_oakley_vines_leave_the_hand_and_fan_toward_the_enemy() -> void:
	var p: Node = _make_player(OAKLEY)
	p.facing = "left"
	_fake_enemy(p.global_position + Vector2(200.0, 0.0))
	p._skill_oakley_vines()
	assert(p.is_cast_rooted(), "sarmaşık gönderirken sabit")
	assert(p.facing == "right", "sarmaşıkların gittiği yöne döner: %s" % p.facing)
	var feet: Vector2 = p.global_position + VineScript.CASTER_FEET_OFFSET
	var vines: Array = get_tree().get_nodes_in_group("oakley_vines")
	assert(vines.size() == 3)
	for v in vines:
		assert(v.is_launching(), "önce elden fırlar")
		assert(v._launch_from.y < feet.y - 10.0 and v._launch_from.x > p.global_position.x, "çıkış noktası sağdaki el, ayak değil")
		assert(v._launch_to.x > feet.x + 30.0, "iniş hedef yönünde - elden çıkınca ters yöne gitmez")
		v._process(VineScript.LAUNCH_MAX_TIME + 0.01)
		assert(not v.is_launching() and v.global_position.distance_to(v._launch_to) < 0.01, "yere inince normal sarmaşık")
	_cleanup()


func test_oakley_tree_bends_down_and_roots() -> void:
	var p: Node = _make_player(OAKLEY)
	p._skill_oakley_tree()
	assert(p.is_cast_rooted(), "Hayat Ağacı ekerken sabit")
	assert(str(p.anim.animation).begins_with("pickup_"))
	_cleanup()
