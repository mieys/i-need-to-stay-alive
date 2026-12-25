extends Node


const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const MelekGlide := preload("res://scripts/melek_glide.gd")
const HaloTable := preload("res://scripts/melek_halo_table.gd")
const STEP := 1.0 / 60.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _player(char_id: int = 10) -> Node2D:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = 1
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.set_physics_process(false)
	p.global_position = Vector2(100.0, 100.0)
	p.max_health = 100.0
	p.health = 100.0
	return p


func _ally(char_id: int, pos: Vector2, hp: float) -> Node2D:
	var rp: Node2D = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.set_physics_process(false)
	rp.setup(77 + _spawned.size(), char_id, "P")
	rp.global_position = pos
	rp.set("max_health", 100.0)
	rp.set("health", hp)
	return rp


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _run(p: Node2D, dir: Vector2, seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		p._process_melek_glide_lift(STEP)
		p._update_melek_glide(dir, STEP)
		p._update_facing(dir)
		p._update_animation(dir.length() > 0.1)


func test_glide_needs_a_hurt_ally_ahead() -> void:
	var p: Node2D = _player()
	var a: Node2D = _ally(7, Vector2(500.0, 100.0), 31.0)
	var base: float = p.get_effective_move_speed()
	_run(p, Vector2.RIGHT, 0.1)
	assert(not p._melek_gliding, "canı %31 olan dosta kanatlanmaz")
	a.set("health", 30.0)
	_run(p, Vector2.RIGHT, 0.1)
	assert(not p._melek_gliding, "tam %30 altında sayılmaz")
	a.set("health", 29.0)
	_run(p, Vector2.LEFT, 0.1)
	assert(not p._melek_gliding, "dosttan uzaklaşırken kanatlanmaz")
	_run(p, Vector2.ZERO, 0.1)
	assert(not p._melek_gliding, "dururken kanatlanmaz")
	_run(p, Vector2.RIGHT, 0.1)
	assert(p._melek_gliding, "dosta doğru koşarken kanatlanır")
	assert(is_equal_approx(p.get_effective_move_speed(), base * 1.5), "%%50 hız: %s / %s" % [p.get_effective_move_speed(), base])
	assert(String(p.anim.animation) == "takeoff_right", "önce havalanma klibi: %s" % p.anim.animation)
	_run(p, Vector2.RIGHT, 0.4)
	assert(String(p.anim.animation) == "glide_right", "sonra süzülme klibi: %s" % p.anim.animation)
	assert(is_equal_approx(p.anim.offset.y, p.cadi_base_offset.y - MelekGlide.LIFT_ART), "6 piksel yükselir: %s" % p.anim.offset)
	assert(p.pixie_hover < 0.0, "sırttaki silah da kalkar")
	a.set("health", 60.0)
	_run(p, Vector2.RIGHT, 0.05)
	assert(not p._melek_gliding and is_equal_approx(p.get_effective_move_speed(), base), "dost iyileşince hız biter")
	assert(String(p.anim.animation) == "landing_right", "iniş klibi: %s" % p.anim.animation)
	_run(p, Vector2.RIGHT, 0.5)
	assert(p.anim.offset.is_equal_approx(p.cadi_base_offset) and is_zero_approx(p.pixie_hover), "yere iner")
	assert(not String(p.anim.animation).begins_with("landing_"), "normal klibe döner")
	_cleanup()


func test_arrival_downed_dead_and_space() -> void:
	var p: Node2D = _player()
	var a: Node2D = _ally(7, Vector2(300.0, 100.0), 10.0)
	_run(p, Vector2.RIGHT, 0.1)
	assert(p._melek_gliding, "uçuyor")
	p.global_position = Vector2(245.0, 100.0)
	_run(p, Vector2.RIGHT, 0.05)
	assert(p._melek_gliding, "55 birimde hâlâ uçuyor")
	p.global_position = Vector2(260.0, 100.0)
	_run(p, Vector2.RIGHT, 0.05)
	assert(not p._melek_gliding, "dostun yanına varınca iner")
	p.global_position = Vector2(100.0, 100.0)
	a.set("health", 90.0)
	a.set("is_downed", true)
	_run(p, Vector2.RIGHT, 0.05)
	assert(p._melek_gliding, "yere serilen dosta da kanatlanır")
	a.set("is_dead", true)
	_run(p, Vector2.RIGHT, 0.05)
	assert(not p._melek_gliding, "kalıcı ölüye kanatlanmaz")
	a.set("is_dead", false)
	a.set("is_indoors", true)
	_run(p, Vector2.RIGHT, 0.05)
	assert(not p._melek_gliding, "evin içindeki dosta dışarıdan kanatlanmaz")
	a.set("is_indoors", false)
	p.set("_cast_root_left", 0.5)
	_run(p, Vector2.RIGHT, 0.05)
	assert(not p._melek_gliding, "bağ yollarken kanatlanmaz")
	_cleanup()


func test_other_characters_do_not_glide() -> void:
	var p: Node2D = _player(7)
	_ally(10, Vector2(400.0, 100.0), 5.0)
	_run(p, Vector2.RIGHT, 0.3)
	assert(not p._melek_gliding and is_equal_approx(p._melek_glide_mult(), 1.0), "yalnız Seraphine kanatlanır")
	_cleanup()


func test_puppet_lifts_from_the_clip_name() -> void:
	_player(7)
	var rp: Node2D = _ally(10, Vector2(200.0, 100.0), 100.0)
	var base: Vector2 = rp.anim.offset
	for clip: String in ["takeoff_left", "glide_left"]:
		rp.update_position_and_anim_from_net(Vector2(200.0, 100.0), clip)
		assert(String(rp.anim.animation) == clip, "kukla klibi oynar: %s" % clip)
		for i in 15:
			rp._process_melek_glide_remote(STEP)
	assert(is_equal_approx(rp.anim.offset.y, base.y - MelekGlide.LIFT_ART), "kukla yükselir: %s" % rp.anim.offset)
	rp.anim.set_frame_and_progress(5, 0.0)
	rp.update_position_and_anim_from_net(Vector2(200.0, 100.0), "glide_up")
	assert(rp.anim.frame == 5, "yön değişince kanat çırpma baştan başlamaz")
	rp.update_position_and_anim_from_net(Vector2(200.0, 100.0), "landing_up")
	for i in 20:
		rp._process_melek_glide_remote(STEP)
	assert(rp.anim.offset.is_equal_approx(base), "kukla iner: %s" % rp.anim.offset)
	_cleanup()


func test_ultimate_during_glide_lands_on_the_real_offset() -> void:
	var p: Node2D = _player()
	_ally(7, Vector2(500.0, 100.0), 10.0)
	_run(p, Vector2.RIGHT, 0.5)
	assert(p.anim.offset.y < p.cadi_base_offset.y - 1.0, "havada")
	var fx: Node2D = (load("res://scenes/fx_melek_ascend.tscn") as PackedScene).instantiate()
	p.add_child(fx)
	p._process_melek_glide_lift(STEP)
	fx.free()
	assert(p.anim.offset.is_equal_approx(p.cadi_base_offset), "ulti bitince havada asılı kalmaz: %s" % p.anim.offset)
	assert(not p.has_meta(MelekGlide.ASCEND_META), "işaret temizlenir")
	_cleanup()


func test_clips_and_halo_points_exist() -> void:
	var sf: SpriteFrames = load("res://assets/characters/melek_frames.tres")
	for d: String in ["down", "left", "right", "up"]:
		assert(sf.get_frame_count("takeoff_" + d) == 6 and sf.get_frame_count("landing_" + d) == 6 and sf.get_frame_count("glide_" + d) == 8, d)
		for i in 8:
			var at: AtlasTexture = sf.get_frame_texture("glide_" + d, i)
			assert(at.region.size == Vector2(96, 96) and HaloTable.POINTS["glide"].has(Vector2i(at.region.position)), "hale noktası: %s %d" % [d, i])
