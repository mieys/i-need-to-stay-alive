extends Node

## Madde 859 (kullanıcı: "Elara'nın Q veya R yeteneği aktifleşince şarjörlü silahların şarjörü anında dolsun, saldırı hızı bekleme süresi de
## sıfırlansın, anında ateşlensinler"): player.gd _elara_ready_weapons -> weapon.gd refill_magazine + reset_attack_cooldown.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const S: GDScript = preload("res://scripts/spiritual_skills.gd")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_spirit: String = ""


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	_prev_spirit = GameManager.selected_spiritual
	GameManager.selected_char_id = 8
	GameManager.selected_character = Characters.get_def(8)["skill"]
	GameManager.selected_spiritual = S.PARA
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	return player


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.merchant_zone_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	GameManager.selected_spiritual = _prev_spirit
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _weapon(player: Node, key: String) -> Node:
	player.buy_weapon_copy(key, 1)
	for w in player.owned_weapon_nodes:
		if w.get_meta("shop_key", "") == key:
			return w
	return null


## Süren yavaş tur: 3 sn aralık.
func _slow_cycle(w: Node) -> void:
	w.fire_timer.start(3.0)
	w.fire_timer.wait_time = 3.0


func _assert_ready(w: Node) -> void:
	assert(not w.is_reloading, "doldurma bitmiş olmalı")
	assert(w.current_ammo == w.max_ammo, "şarjör dolu olmalı: %d / %d" % [w.current_ammo, w.max_ammo])
	assert(w.fire_timer.time_left <= 0.011, "ilk atış hemen: kalan %f" % w.fire_timer.time_left)
	var expected: float = maxf(0.05, w._mag_next_gap(maxf(0.05, w._effective_fire_wait())))
	assert(absf(w.fire_timer.wait_time - expected) < 0.0001, "sonraki aralık güncel hızdan: %f vs %f" % [w.fire_timer.wait_time, expected])


func test_q_finishes_a_reload_and_resets_the_cooldown() -> void:
	var player: Node = _make_player()
	var w: Node = _weapon(player, "tabanca")
	assert(w != null and w.max_ammo > 0, "şarjörlü silah alınmalı")
	_slow_cycle(w)
	w.current_ammo = 0
	w._start_reload()
	assert(w.is_reloading, "ön koşul: doldurma sürüyor")
	player._skill_elara_true_damage()
	_assert_ready(w)
	_cleanup()


func test_r_tops_up_a_half_magazine_and_keeps_machine_gun_heat() -> void:
	var player: Node = _make_player()
	var w: Node = _weapon(player, "makineli")
	assert(w != null and w.max_ammo > 0, "makineli alınmalı")
	_slow_cycle(w)
	w.current_ammo = 3
	w._ramp_shots = 20
	player._skill_elara_double_fire()
	_assert_ready(w)
	assert(w._ramp_shots == 20, "yarım şarjör tamamlanınca ısınma korunur")
	player._end_elara_double_fire()
	_cleanup()


func test_cancelled_reload_starts_the_machine_gun_cold() -> void:
	var player: Node = _make_player()
	var w: Node = _weapon(player, "makineli")
	w.current_ammo = 0
	w._ramp_shots = 30
	w._start_reload()
	player._skill_elara_double_fire()
	_assert_ready(w)
	assert(w._ramp_shots == 0, "yeni şarjör yavaş başlar")
	player._end_elara_double_fire()
	_cleanup()


func test_weapons_without_a_magazine_only_reset_the_cooldown() -> void:
	var player: Node = _make_player()
	var w: Node = _weapon(player, "dagger")
	_slow_cycle(w)
	player._skill_elara_true_damage()
	assert(w.max_ammo == 0 and w.current_ammo == 0, "şarjörsüz silahta mermi alanı değişmez")
	assert(w.fire_timer.time_left <= 0.011, "bekleme sıfırlanmalı: %f" % w.fire_timer.time_left)
	_cleanup()
