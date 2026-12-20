extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const SiegeScript: GDScript = preload("res://scripts/house_siege.gd")
const WeaponScript: GDScript = preload("res://scripts/weapon.gd")
const SpiritScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _siege() -> HouseSiege:
	var s: HouseSiege = SiegeScript.new()
	_spawned.append(s)
	add_child(s)
	s.set_process(false)
	s.house_rect = Rect2(Vector2(-80.0, -112.0), Vector2(160.0, 112.0))
	return s


func _make_player(char_id: int, skill: int, pos: Vector2) -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = skill
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.set_process(false)
	player.set_physics_process(false)
	player.global_position = pos
	return player


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_only_support_abilities_work_inside_ward() -> void:
	var s: HouseSiege = _siege()
	var p: Node = _make_player(1, 36, Vector2(0.0, 10.0))
	assert(HouseSiege.sheltered(p) and WeaponScript._holstered(p), "kubbede sığınıyor, silah kında")
	assert(not p.ward_allows("skill") and not p.ward_allows("skill2") and not p.ward_allows("skill3"), "Talon yetenekleri saldırı")
	GameManager.selected_char_id = 10
	GameManager.selected_character = 1
	assert(p.ward_allows("skill") and p.ward_allows("skill2") and p.ward_allows("skill3"), "Seraphine yetenekleri destek")
	GameManager.selected_char_id = 2
	GameManager.selected_character = 33
	assert(not p.ward_allows("skill") and not p.ward_allows("skill2") and p.ward_allows("skill3"), "Oakley: arı ve sarmaşık kapalı, ağaç açık")
	GameManager.selected_char_id = 7
	GameManager.selected_character = 45
	assert(p.ward_allows("skill") and p.ward_allows("skill2") and p.ward_allows("skill3"), "Aldric yetenekleri destek")
	p.global_position = Vector2(0.0, 500.0)
	GameManager.selected_char_id = 1
	GameManager.selected_character = 36
	assert(not WeaponScript._holstered(p) and p.ward_allows("skill") and p.ward_allows("skill2") and p.ward_allows("skill3"), "dışarıda her şey açık")
	p.global_position = Vector2(0.0, 10.0)
	s.shield = 0.0
	s._set_ward_down(true)
	assert(not WeaponScript._holstered(p) and p.ward_allows("skill"), "kalkan kırılınca silah ve yetenekler geri gelir")
	_cleanup()


func test_adc_spirit_is_blocked_inside_ward() -> void:
	var s: HouseSiege = _siege()
	var p: Node = _make_player(1, 36, Vector2(0.0, 10.0))
	var prev: String = GameManager.selected_spirit_id if "selected_spirit_id" in GameManager else ""
	assert(s.ward_up())
	assert(p.ward_allows("spirit") == (p.get_spirit_id() != SpiritScript.ADC), "yalnız Adc kapalı")
	if not prev.is_empty():
		GameManager.selected_spirit_id = prev
	_cleanup()


func test_nothing_from_a_sheltered_player_hurts() -> void:
	var s: HouseSiege = _siege()
	var p: Node = _make_player(1, 36, Vector2(0.0, 10.0))
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_spawned.append(e)
	e.set_process(false)
	e.set_physics_process(false)
	e.global_position = Vector2(0.0, 400.0)
	var before: float = e.health + e.item_shield_hp
	BalanceLogScript.tag(&"s:evcil_ayi")
	e.take_damage(50.0)
	e.take_damage(50.0)
	assert(is_equal_approx(e.health + e.item_shield_hp, before), "sığınan oyuncunun hiçbir hasarı işlemez")
	p.global_position = Vector2(0.0, 500.0)
	e.take_damage(50.0)
	assert(e.health + e.item_shield_hp < before, "dışarıda hasar işler")
	assert(HouseSiege.muted(p, e) == false, "dışarıdaki birim dışarıdaki sahiple susmaz")
	e.global_position = Vector2(0.0, 10.0)
	assert(HouseSiege.muted(p, e), "kubbenin içine kurulan birim de ateş etmez")
	s.shield = 0.0
	s._set_ward_down(true)
	assert(not HouseSiege.muted(p, e), "kalkan yokken susturma yok")
	_cleanup()


func test_blocked_skill_press_is_refused_with_warning() -> void:
	var _s: HouseSiege = _siege()
	var p: Node = _make_player(1, 36, Vector2(0.0, 10.0))
	p.level = 50
	assert(not p._skill_slot_unlocked_or_warn("skill"), "kubbede saldırı tuşu reddedilir")
	p.global_position = Vector2(0.0, 500.0)
	assert(p._skill_slot_unlocked_or_warn("skill"), "dışarıda çalışır")
	_cleanup()
