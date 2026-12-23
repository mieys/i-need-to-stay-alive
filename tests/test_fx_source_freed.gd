extends Node

const Abilities: GDScript = preload("res://scripts/enemy_abilities.gd")


func _fx_nodes(script_file: String) -> Array:
	var out: Array = []
	for c: Node in get_children():
		if c.is_queued_for_deletion():
			continue
		var s: Script = c.get_script() as Script
		if s != null and s.resource_path.get_file() == script_file:
			out.append(c)
	return out


func _cleanup() -> void:
	for c: Node in get_children():
		c.free()


func test_boulder_lands_without_error_after_its_thrower_is_freed() -> void:
	get_tree().current_scene = self
	var thrower := Node2D.new()
	add_child(thrower)
	var rock: Node2D = Abilities.spawn_world_fx(get_tree(), "creature_boulder", Vector2.ZERO, {"warn": 5.0, "radius": 40.0}, true, thrower, 10.0)
	thrower.free()
	rock.call("_land")
	assert(rock.get("_landed") == true)
	assert(_fx_nodes("creature_slam.gd").is_empty(), "atan yaratık silindiyse çarpma iptal (ölü atıcıyla aynı davranış)")
	_cleanup()


func test_boulder_from_a_living_thrower_and_from_a_puppet_still_slams() -> void:
	get_tree().current_scene = self
	var thrower := Node2D.new()
	add_child(thrower)
	var rock: Node2D = Abilities.spawn_world_fx(get_tree(), "creature_boulder", Vector2.ZERO, {"warn": 5.0, "radius": 40.0}, true, thrower, 10.0)
	rock.call("_land")
	assert(_fx_nodes("creature_slam.gd").size() == 1, "atan yaşıyorsa çarpma doğar")
	_cleanup()
	get_tree().current_scene = self
	var puppet: Node2D = Abilities.spawn_world_fx(get_tree(), "creature_boulder", Vector2.ZERO, {"warn": 5.0, "radius": 40.0}, false)
	puppet.call("_land")
	assert(_fx_nodes("creature_slam.gd").size() == 1, "istemci görselinde kaynak yok, çarpma yine doğar")
	_cleanup()


func test_acid_spit_lands_and_breaks_after_its_thrower_is_freed() -> void:
	get_tree().current_scene = self
	var thrower := Node2D.new()
	add_child(thrower)
	var data: Dictionary = {"style": "spit", "acid": 5.0, "dir": Vector2.RIGHT, "speed": 100.0}
	var spit: Node2D = Abilities.spawn_world_fx(get_tree(), "creature_shot", Vector2.ZERO, data, true, thrower, 5.0)
	thrower.free()
	spit.call("_land")
	assert(float(spit.get("_poof")) >= 0.0, "mermi kırılır, havada asılı kalmaz")
	assert(_fx_nodes("enemy_acid_pool.gd").size() == 1, "asit gölü yine düşer")
	_cleanup()


class Victim extends Node2D:
	var taken: float = 0.0

	func take_damage(amount: float, _source: Node = null) -> void:
		taken += amount


func test_dome_still_protects_after_the_attacker_is_freed() -> void:
	get_tree().current_scene = self
	var siege: HouseSiege = HouseSiege.new()
	add_child(siege)
	siege.set_process(false)
	siege.house_rect = Rect2(Vector2.ZERO, Vector2(160.0, 112.0))
	var inside := Victim.new()
	add_child(inside)
	inside.global_position = siege.ward_center()
	assert(HouseSiege.ward_catches(inside.global_position + Vector2(0.0, HouseSiege.PLAYER_FEET)), "kurulum: oyuncu kubbenin içinde")
	var caster := Node2D.new()
	add_child(caster)
	caster.global_position = siege.ward_center() + Vector2(2000.0, 0.0)
	caster.free()
	Abilities.deal_special_damage(inside, 10.0, caster, "acid")
	assert(inside.taken == 0.0, "atanı silinmiş asit de kubbeye çarpar: %f" % inside.taken)
	_cleanup()


func test_vine_tree_root_arriving_on_a_freed_enemy_is_quiet() -> void:
	var tree_script: GDScript = load("res://scripts/oakley_tree.gd")
	var tree: Node2D = tree_script.new()
	var target := Node2D.new()
	add_child(target)
	var arrive: Callable = tree._on_root_arrive.bind(target)
	target.free()
	arrive.call()
	assert(not tree_script._targetable(target), "silinmiş düşman hedef sayılmaz")
	tree.free()


class FakeBoss extends Node2D:
	pass


func test_pumpkin_salvo_keeps_firing_after_its_target_is_freed() -> void:
	get_tree().current_scene = self
	var kit: RefCounted = load("res://scripts/pumpkin_boss.gd").new()
	var boss := FakeBoss.new()
	add_child(boss)
	kit.e = boss
	var target := Node2D.new()
	add_child(target)
	var shot: Callable = kit._fire_one.bind(target, 0, 1)
	target.free()
	shot.call()
	var balls: int = 0
	for c: Node in get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("boss_spell.gd"):
			balls += 1
	assert(balls == 1, "hedef silinse de salvo sürer: %d" % balls)
	_cleanup()


func test_weapon_swing_sound_delay_survives_a_freed_player() -> void:
	var sound: Node = load("res://scripts/melee_swing_sound.gd").new()
	add_child(sound)
	var player := AudioStreamPlayer2D.new()
	add_child(player)
	var later: Callable = sound._play_one.bind(player, 1.0)
	player.free()
	later.call()
	sound.free()


func test_vine_tree_with_a_freed_caster_stays_quiet() -> void:
	get_tree().current_scene = self
	var tree_script: GDScript = load("res://scripts/oakley_tree.gd")
	var caster := Node2D.new()
	add_child(caster)
	var tree: Node2D = tree_script.spawn(self, Vector2.ZERO, caster)
	caster.free()
	assert(tree.is_cosmetic(), "silinmiş caster'lı ağaç kök atmaz")
	for i in 30:
		tree._process(0.5)
		if tree.is_queued_for_deletion():
			break
	tree.free()
	_cleanup()
