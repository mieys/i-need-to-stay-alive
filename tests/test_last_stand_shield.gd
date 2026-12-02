extends Node

## SON KALKAN (2026-12-02): can %10'un altına inince mana kalkanı kendiliğinden açılır + 3 sn +%25 soğurma. Tek vuruşta eşiği aşan darbede eşiğe
## kadarki pay normal oranla, altına inen pay bonuslu oranla hesaplanır (bonus devreye girmeden tek yenmez).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_enchant: String = ""


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.set_physics_process(false)
	p.dodge_chance = 0.0
	p.max_health = 100.0
	p.health = 100.0
	p.item_shield_max = 500.0
	p.item_shield_hp = 500.0
	p.shield_protection = 0.5
	p.damage_taken_mult = 1.0
	p._skip_early_softening = true
	_prev_enchant = GameManager.shield_enchant
	GameManager.shield_enchant = "shield_kale"
	return p


func _cleanup() -> void:
	GameManager.shield_enchant = _prev_enchant
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_hit_above_threshold_does_not_trigger() -> void:
	var p: Node = _make_player()
	p.mana_shield_on = true
	p.take_damage(20.0, null)
	assert(is_equal_approx(p._last_stand_timer, 0.0), "eşiğin üstünde kalan darbe tetiklemez")
	assert(p._last_stand_armed)
	assert(is_equal_approx(p.health, 90.0), "normal %%50 soğurma: %s" % p.health)
	_cleanup()


func test_crossing_hit_blends_absorption_shield_on() -> void:
	var p: Node = _make_player()
	p.mana_shield_on = true
	p.health = 20.0 ## eşik 10 -> bütçe 10
	p.take_damage(40.0, null)
	## d0 = 20 > 10 -> pay 0,5; karışık oran 0,5*0,5 + 0,5*0,75 = 0,625 -> 25 soğurulur, 15 cana işler
	assert(is_equal_approx(p.health, 5.0), "karışık soğurma: %s" % p.health)
	assert(p._last_stand_timer > 0.0, "tetiklendi")
	assert(not p._last_stand_armed, "tekrar tetiklenmez")
	_cleanup()


func test_big_hit_with_shield_off_opens_shield_and_survives() -> void:
	var p: Node = _make_player()
	assert(not p.mana_shield_on)
	p.take_damage(120.0, null)
	## kalkan kapalı: eşiğe kadarki 90 (0,75 pay) soğurulmaz; kalan 0,25 pay %75 soğurulur -> 22,5 soğurulur, 97,5 cana -> 2,5 can
	assert(p.mana_shield_on, "kalkan kendiliğinden açıldı")
	assert(p._last_stand_timer > 0.0)
	assert(is_equal_approx(p.health, 2.5), "tek yemez: %s" % p.health)
	assert(not p.is_dead)
	_cleanup()


func test_bonus_applies_during_window_and_cannot_be_closed() -> void:
	var p: Node = _make_player()
	p.mana_shield_on = true
	p._last_stand_timer = 3.0
	p._last_stand_armed = false
	p.health = 50.0
	p.take_damage(40.0, null)
	assert(is_equal_approx(p.health, 40.0), "pencerede %%75 soğurma: %s" % p.health)
	p._toggle_opened_msec["mana"] = -1000000 ## aç-kapa koruması geçmiş: kapatmayı yalnız Son Kalkan engeller
	p.toggle_mana_shield()
	assert(p.mana_shield_on, "Son Kalkan süresince kapatılamaz")
	p._process_last_stand(3.5)
	assert(is_equal_approx(p._last_stand_timer, 0.0), "3 sn sonra biter")
	_cleanup()


func test_rearms_only_after_health_recovers() -> void:
	var p: Node = _make_player()
	p.health = 5.0
	p._process_last_stand(0.016)
	assert(p._last_stand_timer > 0.0 and p.mana_shield_on, "hasar dışı düşüşte de kare başına tetiklenir")
	p._last_stand_timer = 0.0
	p._process_last_stand(0.016)
	assert(is_equal_approx(p._last_stand_timer, 0.0), "can hâlâ düşükken yeniden tetiklenmez")
	p.health = 50.0
	p._process_last_stand(0.016)
	assert(p._last_stand_armed, "can %10'a çıkınca yeniden kurulur")
	_cleanup()
