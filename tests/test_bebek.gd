extends Node

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const BabaanneScript: GDScript = preload("res://scripts/babaanne_npc.gd")
const BebekScript: GDScript = preload("res://scripts/bebek_npc.gd")
const DIRS: Array[String] = ["down", "left", "right", "up"]


class FakePlayer extends CharacterBody2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var is_chat_typing: bool = false
	var health: float = 100.0
	var max_health: float = 100.0

	func heal(amount: float, _boost: bool = true, _src: StringName = &"") -> void:
		health = minf(max_health, health + amount)

	func is_indoors_now() -> bool:
		return is_indoors


var _spawned: Array = []


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	GameManager.babaanne_target = null
	GameManager.babaanne_dead = false
	GameManager.bebek_kacirildi = false


func _make_house() -> Dictionary:
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	_track(p)
	p.global_position = Vector2(-9000.0, -9000.0)
	var house: Node2D = HouseInteriorScript.new()
	add_child(house)
	_track(house)
	house.set_process(false)
	var bab = house.get_babaanne()
	var baby = house.get_bebek()
	bab.set_process(false)
	baby.set_process(false)
	return {"house": house, "player": p, "bab": bab, "baby": baby}


func _step(nodes: Array, seconds: float, dt: float = 0.1) -> void:
	var t: float = 0.0
	while t < seconds:
		for n in nodes:
			if is_instance_valid(n):
				n._process(dt)
		t += dt


func test_baby_frames_have_four_directions() -> void:
	var sf: SpriteFrames = load("res://assets/npc/bebek/bebek_frames.tres")
	assert(sf != null, "bebek_frames.tres yüklenemedi")
	for base in ["idle", "walk", "play", "cry"]:
		for d in DIRS:
			assert(sf.has_animation("%s_%s" % [base, d]), "%s_%s yok" % [base, d])
	assert(sf.get_frame_count("cry_down") == 4, "ağlama 4 kare (gözyaşı + hıçkırık)")
	assert(sf.get_frame_texture("idle_down", 0).get_size() == Vector2(48, 48), "kareler 48x48")


func test_house_spawns_baby_linked_to_grandma() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	assert(baby != null and is_instance_valid(baby), "evde bebek var")
	assert(bab.baby == baby and baby.granny == bab, "bebek ile babaanne birbirine bağlı")
	assert(baby.get_parent() == bab.get_parent(), "bebek de ev içinde")
	assert(bab.is_open(baby.feet()), "bebek yürünebilir zeminde başlar")
	assert(not baby._cells.is_empty(), "dolaşacağı hücreler var")
	_cleanup()


func test_schedule_is_mostly_baby_care() -> void:
	var baby_t: int = 0
	for t in 600:
		if BabaanneScript.activity_at(float(t), 0) == BabaanneScript.Act.BABY:
			baby_t += 1
		assert(BabaanneScript.activity_at(float(t), 0, false) != BabaanneScript.Act.BABY, "bebek yokken bebek işi yok")
	assert(baby_t >= 300, "günün çoğu bebekle: %d / 600" % baby_t)


func test_grandma_goes_to_baby_and_tends_it() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	bab._clock_override = 60.0
	bab._day_override = 0
	bab._resume()
	_step([bab, baby], 40.0)
	assert(bab.activity == BabaanneScript.Act.BABY, "bebek vakti")
	assert(bab.feet().distance_to(baby.feet()) <= BebekScript.PLAY_RADIUS, "babaanne bebeğin yanında: %s" % bab.feet().distance_to(baby.feet()))
	var tending: int = 0
	for i in 60:
		_step([bab, baby], 0.5)
		if bab.is_tending_baby():
			tending += 1
	assert(tending >= 30, "çoğu an bebekle ilgilenir: %d / 60" % tending)
	_cleanup()


func test_baby_sleeps_in_grandmas_bed() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	if not bab.bed_origin.is_finite():
		_cleanup()
		return
	bab._clock_override = 480.0
	bab._day_override = 0
	bab._resume()
	_step([bab, baby], 60.0)
	assert(bab.is_sleeping(), "babaanne uyuyor")
	assert(baby.in_bed and not baby.visible, "bebek yanında yatakta")
	bab._clock_override = 15.0
	_step([bab, baby], 2.0)
	assert(not baby.in_bed and baby.visible, "sabah bebek kalkar")
	_cleanup()


func test_baby_follows_grandma_outside_and_falls_when_she_dies() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	var world: Node2D = _track(Node2D.new())
	add_child(world)
	bab.go_outside(world, Vector2(400.0, 400.0))
	assert(baby.outside and baby.get_parent() == world, "bebek de dışarı çıktı")
	assert(bab.is_holding_baby() and baby.held and not baby.visible, "babaanne bebeği kucağında taşır")
	assert(bab.current_clip().begins_with("carry_"), "kucak klibi: %s" % bab.current_clip())
	bab.set_feet(bab.feet() + Vector2(60.0, 0.0))
	_step([baby], 0.2)
	assert(baby.feet_world().distance_to(bab.feet_world()) < 1.0, "kucaktaki bebek babaanneyle gider")
	bab._scared = true
	bab._out_check = 99.0
	bab.stop_walking()
	bab._behave_outside(0.1)
	assert(bab.current_clip().begins_with("carry_cry_"), "korkunca kucaktaki bebek ağlar: %s" % bab.current_clip())
	bab.die()
	assert(baby.fallen and baby.visible and not baby.held, "babaanne ölünce bebek yere düşer")
	assert(bab.current_clip().begins_with("death_"), "babaanne ölüm klibi")
	assert(GameManager.bebek_kacirildi, "oyun sonu: bebek kaçırıldı")
	assert(baby.current_clip().begins_with("cry_"), "ağlar")
	var foe := Node2D.new()
	world.add_child(foe)
	_track(foe)
	foe.global_position = baby.feet_world() + Vector2(50.0, 0.0)
	baby.kidnapper = foe
	_step([baby], 0.2)
	assert(baby.feet_world().distance_to(foe.global_position + BebekScript.CARRY_RAISE) < 1.0, "yaratık bebeği taşıyor")
	foe.global_position += Vector2(80.0, 20.0)
	_step([baby], 0.2)
	assert(baby.feet_world().distance_to(foe.global_position + BebekScript.CARRY_RAISE) < 1.0, "yaratıkla birlikte gider")
	_cleanup()


func test_baby_comes_back_home_with_grandma() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	var interior: Node = bab.get_parent()
	var world: Node2D = _track(Node2D.new())
	add_child(world)
	bab.go_outside(world, Vector2(400.0, 400.0))
	bab._enter_home()
	assert(not baby.outside and baby.get_parent() == interior, "bebek de eve döndü")
	assert(not baby.held and baby.visible and bab.is_open(baby.feet()), "evde kucaktan iner")
	assert(bab.has_baby(), "babaanne yine bebekle ilgilenebilir")
	_cleanup()


func test_grandma_has_carry_clips_and_baby_feet_line_matches() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	var sf: SpriteFrames = bab.sprite.sprite_frames
	for base in ["carry_idle", "carry_walk", "carry_rock", "carry_cry"]:
		for d in DIRS:
			assert(sf.has_animation("%s_%s" % [base, d]), "%s_%s yok" % [base, d])
	var g_img: Image = bab.sprite.sprite_frames.get_frame_texture("idle_down", 0).get_image()
	var b_img: Image = baby.sprite.sprite_frames.get_frame_texture("idle_down", 0).get_image()
	var g_bottom: float = float(g_img.get_used_rect().end.y) + bab.sprite.offset.y
	var b_bottom: float = float(b_img.get_used_rect().end.y) + baby.sprite.offset.y
	assert(is_equal_approx(g_bottom, b_bottom), "bebeğin ayağı babaanneninkiyle aynı çizgide (derinlik): %s / %s" % [g_bottom, b_bottom])
	_cleanup()


func test_grandma_picks_baby_up_rocks_and_puts_it_down() -> void:
	var w: Dictionary = _make_house()
	var bab = w["bab"]
	var baby = w["baby"]
	bab._clock_override = 60.0
	bab._day_override = 0
	bab._resume()
	seed(20261213)
	var held_seen: bool = false
	var down_after: bool = false
	for i in 3000:
		_step([bab, baby], 0.1)
		if bab.is_holding_baby():
			held_seen = true
			assert(not baby.visible and baby.held, "kucaktayken bebek ayrıca çizilmez")
			assert(bab.current_clip().begins_with("carry_"), "kucak klibi: %s" % bab.current_clip())
		elif held_seen:
			down_after = true
			break
	assert(held_seen, "babaanne bebeği kucağına alır")
	assert(down_after, "sonra yere bırakır (kucakta: %s, akt: %d, faz: %s, t %.1f / %.1f)" % [bab.is_holding_baby(), bab.activity, bab._phase, bab._baby_t, bab._baby_dur])
	assert(baby.visible and bab.is_open(baby.feet()), "bırakılan bebek görünür ve zeminde")
	_cleanup()
