extends Node

## Şovalye R (Koruma Baloncuğu) açılışı (2026-12-02): %20 kalkan eşiği kalktı; açılır açılmaz kalkan azami değerin %20'si kadar yenilenir,
## zaten %100'deyse geçici olarak %120'ye çıkar ve o fazlalık doğal yenilenme / heal_shield ile kırpılmaz.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const SOVALYE := 7

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 0


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _make_knight(hp: float) -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = SOVALYE
	GameManager.selected_character = int(Characters.DEFS[SOVALYE]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.item_shield_max = 1000.0
	player.item_shield_hp = hp
	return player


func test_open_refills_20_percent_even_below_old_threshold() -> void:
	var p: Node = _make_knight(50.0) ## eskiden %20 altı = açılamazdı
	p.call("_skill_paladin_ulti")
	assert(is_equal_approx(p.item_shield_hp, 250.0), "50 + yüzde 20 (200) = 250: %f" % p.item_shield_hp)
	_cleanup()


func test_open_caps_at_max_when_not_full() -> void:
	var p: Node = _make_knight(900.0)
	p.call("_skill_paladin_ulti")
	assert(is_equal_approx(p.item_shield_hp, 1000.0), "dolu değilken azami değeri aşmaz: %f" % p.item_shield_hp)
	_cleanup()


func test_open_at_full_goes_to_120_and_overshield_is_not_clipped() -> void:
	var p: Node = _make_knight(1000.0)
	p.call("_skill_paladin_ulti")
	assert(is_equal_approx(p.item_shield_hp, 1200.0), "doluyken geçici yüzde 120: %f" % p.item_shield_hp)
	p.heal_shield(50.0, false, false)
	assert(is_equal_approx(p.item_shield_hp, 1200.0), "heal_shield fazla kalkanı kırpmaz: %f" % p.item_shield_hp)
	p.call("_process_shield_regen_tick", 10.0)
	assert(is_equal_approx(p.item_shield_hp, 1200.0), "doğal yenilenme fazla kalkanı kırpmaz: %f" % p.item_shield_hp)
	_cleanup()


func test_no_shield_at_all_still_refuses() -> void:
	var p: Node = _make_knight(0.0)
	p.item_shield_max = 0.0
	p.call("_activate_skill3")
	assert(not p.paladin_zone_active, "kalkanı hiç olmayan Şovalye ultiyi açamaz")
	_cleanup()
