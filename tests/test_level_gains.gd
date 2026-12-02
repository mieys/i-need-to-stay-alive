extends Node

## KARAKTER BAŞINA SEVİYE ARTIŞI (2026-11-19, Characters.LEVEL_GAINS): her seviye atlayışta (11+ dilimi yok, hep aynı) tablodaki Can / Saldırı Gücü /
## Can Yenilenmesi kazanılır; her karakterin bir kaydı olmalı.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")


func test_every_character_has_level_gains() -> void:
	for id in Characters.DEFS.keys():
		assert(Characters.LEVEL_GAINS.has(id), "LEVEL_GAINS'te eksik karakter: %s" % str(id))
		var g: Dictionary = Characters.get_level_gains(int(id))
		for k in ["hp", "ap", "regen"]:
			assert(g.has(k), "%s alanı eksik (id %s)" % [k, str(id)])
			assert(float(g[k]) >= 0.0, "%s negatif olamaz (id %s)" % [k, str(id)])
		assert(float(g["hp"]) > 0.0 and float(g["ap"]) > 0.0, "can ve saldırı gücü artışı > 0 olmalı (id %s)" % str(id))


func test_level_up_applies_character_gains_at_every_level() -> void:
	var saved_id: int = GameManager.selected_char_id
	for id in Characters.LEVEL_GAINS.keys():
		GameManager.selected_char_id = int(id)
		var g: Dictionary = Characters.get_level_gains(int(id))
		var p: Node = PlayerScene.instantiate()
		add_child(p)
		p.set_process(false)
		p.set_physics_process(false)
		var hp0: float = p.max_health
		var ap0: float = p.damage_bonus
		var rg0: float = p.heal_regen_card_bonus
		## 2., 11. ve 25. seviye: 11+ dilimi kalktı, hepsi aynı miktarı vermeli.
		for lvl in [2, 11, 25]:
			p.on_team_leveled_up(lvl)
		assert(absf((p.damage_bonus - ap0) - 3.0 * float(g["ap"])) < 0.001,
			"Saldırı Gücü artışı yanlış (id %s): %s" % [str(id), p.damage_bonus - ap0])
		assert(absf((p.heal_regen_card_bonus - rg0) - 3.0 * float(g["regen"])) < 0.001,
			"Can yenilenmesi artışı yanlış (id %s): %s" % [str(id), p.heal_regen_card_bonus - rg0])
		if int(id) != 13: ## Vampir: her SG ayrıca 1 maks can verir (pasif), bu yüzden can farkı tabloyu aşar
			assert(absf((p.max_health - hp0) - 3.0 * float(g["hp"])) < 0.001,
				"Can artışı yanlış (id %s): %s" % [str(id), p.max_health - hp0])
		else:
			assert(p.max_health - hp0 >= 3.0 * float(g["hp"]) - 0.001, "Vampir canı tablodan az (id 13)")
		p.queue_free()
	GameManager.selected_char_id = saved_id


func test_unknown_character_uses_default_gains() -> void:
	assert(Characters.get_level_gains(9999) == Characters.LEVEL_GAINS_DEFAULT, "listede olmayan id ortak tabloyu kullanmalı")
