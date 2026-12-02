extends Node

## ERKEN OYUN YUMUŞATMASI (madde 854 -> 868): PvE hasarı koşu başında x0,85, 3. dakikada x1,0; PvP ve bariyer aktarımı yumuşatılmaz.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")


func test_ramp() -> void:
	assert(is_equal_approx(GameManager.early_damage_mult_at(0.0), 0.85))
	assert(is_equal_approx(GameManager.early_damage_mult_at(90.0), 0.925))
	assert(is_equal_approx(GameManager.early_damage_mult_at(180.0), 1.0))
	assert(is_equal_approx(GameManager.early_damage_mult_at(900.0), 1.0))


func test_player_takes_softened_pve_but_full_pvp() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var prev_char_id: int = GameManager.selected_char_id
	var prev_character: int = GameManager.selected_character
	var prev_time: float = GameManager.game_time
	var prev_origin: float = GameManager.run_clock_origin
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.set_physics_process(false)
	p.dodge_chance = 0.0
	GameManager.game_time = 0.0
	GameManager.run_clock_origin = 0.0

	var losses: Array[float] = []
	for step: Array in [[false, "pve"], [true, "pve"], [true, "pvp"], [true, "redirect"]]:
		GameManager.early_damage_softening = step[0]
		p.health = p.max_health
		p._last_damage_taken_at_msec = -100000
		match str(step[1]):
			"pve": p.take_damage(20.0, null)
			"pvp": p.take_pvp_damage(20.0, 2)
			"redirect": p.take_redirected_damage(20.0)
		losses.append(p.max_health - p.health)

	GameManager.early_damage_softening = false
	GameManager.game_time = prev_time
	GameManager.run_clock_origin = prev_origin
	GameManager.selected_char_id = prev_char_id
	GameManager.selected_character = prev_character
	p.free()

	assert(losses[0] > 0.0, "hasar işlenmeli")
	assert(is_equal_approx(losses[1], losses[0] * GameManager.EARLY_DAMAGE_START_MULT), "koşu başında x0,85: %s" % str(losses))
	assert(is_equal_approx(losses[2], losses[0]), "PvP yumuşatılmaz: %s" % str(losses))
	assert(is_equal_approx(losses[3], losses[0]), "bariyer aktarımı yumuşatılmaz: %s" % str(losses))
