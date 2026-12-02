extends Node

## Madde 864: yetenekleri silahlarından çok hasar veren oyuncuda Saldırı Hızı kartının ağırlığının yarısı Saldırı Gücü'ne geçer
## (toplam ağırlık aynı). Yetenekleri saldırı hızından yararlanan karakterler muaf.

const Screen := preload("res://scripts/level_up_screen.gd")
const DamageStats := preload("res://scripts/damage_stats.gd")


func test_lead_needs_ability_majority_and_minimum_damage() -> void:
	assert(DamageStats.ability_damage_leads({"w:yay": [1000.0, 1, 0], "s:hadime_lanet": [3000.0, 1, 0]}))
	assert(not DamageStats.ability_damage_leads({"w:yay": [3000.0, 1, 0], "s:hadime_lanet": [1000.0, 1, 0]}))
	assert(not DamageStats.ability_damage_leads({"s:hadime_lanet": [500.0, 1, 0]}), "koşu başında karar yok")
	assert(DamageStats.ability_damage_leads({"w:yay": [1000.0, 1, 0], "s:evo_alan": [3000.0, 1, 0]}), "evrim hasarı yetenek sayılır")
	assert(not DamageStats.ability_damage_leads({"w:yay": [1000.0, 1, 0], "s:kelebek_ruhu": [9000.0, 1, 0],
			"s:ruhani_tank": [9000.0, 1, 0]}), "evcil ve ruhani yetenek sayılmaz")


func test_shift_moves_exact_weight() -> void:
	var pool: Array = [{"id": "damage"}, {"id": "speed"}, {"id": "fire_rate"}]
	var weights: Array = [1.5, 1.0, 1.5]
	Screen._shift_to_attack_power(pool, weights)
	assert(is_equal_approx(weights[0], 2.25) and is_equal_approx(weights[1], 1.0) and is_equal_approx(weights[2], 0.75), str(weights))


func test_shift_needs_both_cards() -> void:
	var weights: Array = [1.5, 1.0]
	Screen._shift_to_attack_power([{"id": "fire_rate"}, {"id": "speed"}], weights)
	assert(is_equal_approx(weights[0], 1.5) and is_equal_approx(weights[1], 1.0), "Saldırı Gücü havuzda yoksa dokunulmaz: %s" % str(weights))


class FakeEvoPlayer extends Node:
	var evos: Array = []

	func has_evo(id: String) -> bool:
		return evos.has(id)


func test_attack_speed_users_are_exempt() -> void:
	var p := FakeEvoPlayer.new()
	for id in [1, 8, 11, 12, 13, 14]:
		assert(Screen._uses_attack_speed(id, p), "muaf olmalı: %d" % id)
	for id in [2, 3, 4, 5, 7, 9, 10, 15]:
		assert(not Screen._uses_attack_speed(id, p), "kurala tabi: %d" % id)
	p.evos = ["assasin_r1"]
	assert(Screen._uses_attack_speed(5, p), "Assasin R evrimiyle muaf")
	p.free()
