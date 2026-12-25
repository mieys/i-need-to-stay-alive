extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const LevelUpScript = preload("res://scripts/level_up_screen.gd")
const Special = preload("res://scripts/level_special_cards.gd")
const Affinity = preload("res://scripts/build_affinity.gd")


func test_flat_shield_card_adds_fixed_amount_per_tier() -> void:
	var old_level: int = GameManager.shield_standart_level
	var old_enchant: String = GameManager.shield_enchant
	GameManager.shield_enchant = ""
	GameManager.shield_standart_level = 1
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	player.refresh_shield_stats()
	var want: Array = [20.0, 35.0, 50.0, 70.0]
	for tier in range(1, 5):
		var flat: float = player.item_shield_power_flat
		var max_before: float = player.item_shield_max
		player.apply_upgrade("shield_flat", tier)
		assert(is_equal_approx(player.item_shield_power_flat - flat, want[tier - 1]), "kademe %d sabit kalkan" % tier)
		assert(is_equal_approx(player.item_shield_max - max_before, want[tier - 1] * (1.0 + player.shield_max_percent)),
			"kademe %d azami kalkan: %s" % [tier, player.item_shield_max - max_before])
	player.free()
	GameManager.shield_standart_level = old_level
	GameManager.shield_enchant = old_enchant


func test_percent_shield_cards_are_rare_and_flat_is_common() -> void:
	assert(LevelUpScript.UPGRADES.any(func(u: Dictionary) -> bool: return str(u["id"]) == "shield_flat"))
	assert(Special.rarity_weight("shield_amount") < 1.0 and Special.rarity_weight("trade_aegis") < 1.0)
	assert(is_equal_approx(Special.rarity_weight("shield_flat"), 1.0))
	assert(Affinity.card_axis("shield_flat") == "shield_amount")
	var screen: Node = LevelUpScript.new()
	var seen: Dictionary = {"shield_flat": 0, "shield_amount": 0}
	seed(4)
	for i in 4000:
		for u: Dictionary in screen._weighted_sample(LevelUpScript.UPGRADES, 2):
			if seen.has(str(u["id"])):
				seen[str(u["id"])] += 1
	screen.free()
	assert(seen["shield_amount"] * 2 < seen["shield_flat"], "yüzdelik kalkan kartı belirgin nadir olmalı: %s" % str(seen))
