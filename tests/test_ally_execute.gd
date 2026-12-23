extends Node

## Pet / asker infazı (madde 1421): evcil ya da ordu askeri iyi bir vuruş (en az %8 maks can) yapar ve yaratığın kalan canı
## vuruşun yarısının (en çok %15) altına düşerse yaratık anında ölür. Oyuncu silahı, boss ve elit etkilenmez.

const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_rat1.tscn")


func _enemy(hp: float) -> Node:
	var e: Node = EnemyScene.instantiate()
	add_child(e)
	e.add_to_group("enemies")
	e.max_health = hp
	e.health = hp
	return e


func _hit(e: Node, amount: float, src: StringName) -> void:
	BalanceLogScript.tag(src)
	e.take_damage(amount)
	BalanceLogScript.take_src()


func test_ally_src_names() -> void:
	assert(Enemy.is_ally_src("s:evcil_ayi") and Enemy.is_ally_src("s:necro_savasci") and Enemy.is_ally_src("s:necro_okcu"), "evcil + necro askerleri")
	assert(Enemy.is_ally_src("s:matthew_kopek") and Enemy.is_ally_src("s:kelebek_ruhu"), "köpek + kelebek")
	assert(not Enemy.is_ally_src("w:yay") and not Enemy.is_ally_src("s:talon_dash") and not Enemy.is_ally_src("") and not Enemy.is_ally_src("s:necro_ruh"), "oyuncunun kendi hasarı değil")


func test_pet_finisher_kills_when_remainder_is_small() -> void:
	var e: Node = _enemy(1000.0)
	e.health = 130.0
	_hit(e, 100.0, &"s:evcil_ayi")
	assert(e.is_dead or e.health <= 0.0, "kalan %%3, vuruş %%10 -> infaz: %s" % e.health)
	e.queue_free()


func test_weak_hit_or_big_remainder_does_not_execute() -> void:
	var a: Node = _enemy(1000.0)
	_hit(a, 50.0, &"s:evcil_ayi")
	assert(not a.is_dead and absf(a.health - 950.0) < 0.5, "%%5 vuruş iyi hasar sayılmaz: %s" % a.health)
	var b: Node = _enemy(1000.0)
	b.health = 300.0
	_hit(b, 100.0, &"s:necro_savasci")
	assert(not b.is_dead and absf(b.health - 200.0) < 0.5, "kalan %%20 > eşik: %s" % b.health)
	a.queue_free()
	b.queue_free()


func test_player_weapon_hit_never_executes() -> void:
	var e: Node = _enemy(1000.0)
	e.health = 130.0
	_hit(e, 100.0, &"w:yay")
	assert(not e.is_dead and absf(e.health - 30.0) < 0.5, "silah vuruşu infaz etmez: %s" % e.health)
	e.queue_free()


func test_flag_is_reset_after_hit_and_elite_is_spared() -> void:
	var e: Node = _enemy(1000.0)
	_hit(e, 10.0, &"s:evcil_ayi")
	assert(not Enemy.ally_hit_next, "bayrak vuruştan sonra sıfırlanır")
	e.queue_free()
	var el: Node = _enemy(1000.0)
	el.is_elite = true
	el.health = 130.0
	_hit(el, 100.0, &"s:evcil_ayi")
	assert(not el.is_dead and absf(el.health - 30.0) < 0.5, "elit infaz edilmez: %s" % el.health)
	el.queue_free()
