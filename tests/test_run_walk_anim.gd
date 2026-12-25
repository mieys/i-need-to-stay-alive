extends Node

## Koşma/yürüme kuralı (kullanıcı 2026-12-16): savaşta koş, savaş dışında yalnız %15 üstü hız bonusuyla koş;
## normal hızın altında ya da yaratık yavaşlatması altında daima yürü.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

var _spawned: Array[Node] = []


func _make_player() -> Node:
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.facing = "down"
	return player


func _clip(player: Node) -> String:
	player._update_animation(true)
	return str(player.anim.animation)


func _cleanup() -> void:
	for n in _spawned:
		n.free()
	_spawned.clear()


func test_out_of_combat_runs_only_above_15_percent() -> void:
	var p: Node = _make_player()
	assert(_clip(p) == "walk_down", "savaş dışı normal hız yürür: %s" % _clip(p))
	p.speed_card_percent = 0.10
	assert(_clip(p) == "walk_down", "%%10 bonus savaş dışında yürür: %s" % _clip(p))
	p.speed_card_percent = 0.20
	assert(_clip(p) == "run_down", "%%20 bonus savaş dışında koşar: %s" % _clip(p))
	_cleanup()


func test_dealing_or_taking_damage_starts_combat_run() -> void:
	var p: Node = _make_player()
	p.match_damage_dealt += 5.0
	assert(_clip(p) == "run_down", "hasar verince koşar: %s" % _clip(p))
	p._run_combat_until_msec = 0
	assert(_clip(p) == "walk_down", "savaş bitince yürür: %s" % _clip(p))
	p.match_damage_taken += 5.0
	assert(_clip(p) == "run_down", "hasar alınca koşar: %s" % _clip(p))
	_cleanup()


func test_below_normal_speed_always_walks() -> void:
	var p: Node = _make_player()
	p.speed_card_percent = -0.08
	p.match_damage_dealt += 5.0
	assert(_clip(p) == "walk_down", "hız azaltan kart savaşta da yürütür: %s" % _clip(p))
	p.speed_card_percent = 0.02
	assert(_clip(p) == "run_down", "net hız normalin üstündeyse savaşta koşar: %s" % _clip(p))
	_cleanup()


func test_creature_slow_always_walks() -> void:
	var p: Node = _make_player()
	p.speed_card_percent = 2.0
	p.match_damage_dealt += 5.0
	p.apply_move_slow(0.2, 2.0)
	assert(_clip(p) == "walk_down", "yavaşlatma yiyen bonusu yüksek olsa da yürür: %s" % _clip(p))
	p._process_move_slow(3.0)
	assert(_clip(p) == "run_down", "yavaşlatma bitince koşar: %s" % _clip(p))
	_cleanup()
