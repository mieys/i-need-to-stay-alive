extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const MetaProgressScript := preload("res://scripts/meta_progress.gd")
const WeaponCombos := preload("res://scripts/weapon_combos.gd")
const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")

const DEFAULT_MAX_WEAPONS := 3
const SHARD_COST_WEAPON := 10
const SHARD_COST_UPGRADE := 2
const SHARD_COST_SHIELD := 2
const SHARD_COST_WUPGRADE := 5
const SHARD_COST_WFINAL := 10
const SHARD_COST_WPLUS := 3
const SHARD_COST_COMBO := 8
const COMBO_LEVEL_COSTS := {2: 8, 3: 12}
const HEART_GOLD := 500
const SHARD_GOLD := 1000


static func heart_gold_cost() -> int:
	return GameManager.apply_shop_discount(HEART_GOLD)


static func shard_gold_cost() -> int:
	return GameManager.apply_shop_discount(SHARD_GOLD)


static func _gold_shortfall_reason(cost: int) -> String:
	return Loc.t("%d altın eksik") % (cost - GameManager.gold) if GameManager.gold < cost else ""


static func heart_block_reason() -> String:
	if GameManager.heart_buy_pending:
		return "Satın alınıyor..."
	if GameManager.local_revives() >= GameManager.local_revive_cap():
		return "Kalplerin dolu"
	return _gold_shortfall_reason(heart_gold_cost())


static func shard_gold_block_reason() -> String:
	return _gold_shortfall_reason(shard_gold_cost())


static func buy_shard_with_gold() -> bool:
	if shard_gold_block_reason() != "":
		return false
	GameManager.spend_shop_gold(shard_gold_cost())
	GameManager.add_weapon_shards(1)
	return true


static func sell_weapon(player: Node, index: int) -> Array:
	if index < 0 or index >= GameManager.owned_weapons.size() or GameManager.owned_weapons.size() <= 1:
		return []
	var entry: Dictionary = GameManager.owned_weapons[index]
	var gold: int = EnchantDefs.sell_refund_gold(entry)
	var shards: int = EnchantDefs.sell_refund_shards(entry)
	if player != null and is_instance_valid(player) and player.has_method("remove_owned_weapon"):
		player.remove_owned_weapon(index)
	GameManager.owned_weapons.remove_at(index)
	GameManager.gold += gold
	GameManager.add_weapon_shards(shards)
	return [gold, shards]


static func weapon_keys() -> Array:
	var out: Array = []
	for key in WeaponCatalogScript.KEYS:
		if MetaProgressScript.is_unlocked(MetaProgressScript.WEAPON, key):
			out.append(key)
	return out


static func max_weapons(player: Node) -> int:
	if player != null and is_instance_valid(player) and player.has_method("get_max_owned_weapons"):
		return int(player.get_max_owned_weapons())
	return DEFAULT_MAX_WEAPONS


static func owned_count(key: String) -> int:
	var n: int = 0
	for entry in GameManager.owned_weapons:
		if str((entry as Dictionary).get("key", "")) == key:
			n += 1
	return n


static func weapon_shard_cost() -> int:
	return SHARD_COST_WEAPON


static func entry_shard_cost(kind: String) -> int:
	match kind:
		"weapon":
			return SHARD_COST_WEAPON
		"shield":
			return SHARD_COST_SHIELD
		"upgrade":
			return SHARD_COST_UPGRADE
		"wupgrade":
			return SHARD_COST_WUPGRADE
		"wfinal":
			return SHARD_COST_WFINAL
		"wplus":
			return SHARD_COST_WPLUS
	return 0


static func shard_shortfall_reason(cost: int) -> String:
	if cost > 0 and GameManager.weapon_shards < cost:
		return Loc.t("Silah parçacığı yetersiz (%d/%d)") % [GameManager.weapon_shards, cost]
	return ""


static func weapon_block_reason(player: Node, key: String) -> String:
	if not WeaponCatalogScript.is_valid(key):
		return "Bilinmeyen silah"
	if not MetaProgressScript.is_unlocked(MetaProgressScript.WEAPON, key):
		return "Silah kilitli (Ruh Mağazası)"
	if GameManager.owns_weapon(key):
		return "Bu silaha zaten sahipsin"
	var max_w: int = max_weapons(player)
	if GameManager.owned_weapons.size() >= max_w:
		return Loc.t("Silah slotları dolu (%d/%d)") % [GameManager.owned_weapons.size(), max_w]
	return shard_shortfall_reason(weapon_shard_cost())


static func can_buy_weapon(player: Node, key: String) -> bool:
	return weapon_block_reason(player, key) == ""


static func buy_weapon(player: Node, key: String) -> bool:
	if not can_buy_weapon(player, key):
		return false
	var shards: int = weapon_shard_cost()
	GameManager.add_weapon_shards(-shards)
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(key, 1, 0, shards))
	if player != null and is_instance_valid(player) and player.has_method("buy_weapon_copy"):
		if not bool(player.buy_weapon_copy(key, 1)):
			GameManager.owned_weapons.pop_back()
			GameManager.add_weapon_shards(shards)
			return false
	return true


static func slot_enchant(slot: int) -> Dictionary:
	if slot < 0 or slot >= GameManager.owned_weapons.size():
		return {}
	var e: Dictionary = GameManager.owned_weapons[slot]
	EnchantDefs.ensure_trait(e)
	return e.get("enchant", {})


static func slot_trait_id(slot: int) -> String:
	return str(slot_enchant(slot).get("id", ""))


static func slot_upgrade_rows(slot: int) -> Array:
	return EnchantDefs.upgrade_rows(slot_trait_id(slot))


static func wupgrade_taken(slot: int, index: int) -> bool:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty():
		return false
	return (EnchantDefs.upgrades_taken(ench) as Array).size() + (1 if EnchantDefs.is_complete(ench) else 0) > index


static func wupgrade_taken_count(slot: int) -> int:
	return (EnchantDefs.upgrades_taken(slot_enchant(slot)) as Array).size()


static func wupgrade_next_index(slot: int) -> int:
	var ench: Dictionary = slot_enchant(slot)
	return (EnchantDefs.upgrades_taken(ench) as Array).size() + (1 if EnchantDefs.is_complete(ench) else 0)


static func wupgrade_is_final(slot: int, index: int = -1) -> bool:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty():
		return false
	return (index if index >= 0 else wupgrade_next_index(slot)) >= EnchantDefs.STEP_CARDS


static func wupgrade_shard_cost(slot: int, index: int = -1) -> int:
	return SHARD_COST_WFINAL if wupgrade_is_final(slot, index) else SHARD_COST_WUPGRADE


static func wupgrade_block_reason(slot: int, index: int = -1) -> String:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty():
		return "Bu silahın geliştirmesi yok"
	if EnchantDefs.is_complete(ench):
		return "Bu geliştirme alındı"
	if index >= 0 and wupgrade_taken(slot, index):
		return "Bu geliştirme alındı"
	if index > wupgrade_next_index(slot):
		return "Önce önceki kademeyi al"
	return shard_shortfall_reason(wupgrade_shard_cost(slot, index))


static func can_buy_wupgrade(slot: int, index: int = -1) -> bool:
	return wupgrade_block_reason(slot, index) == ""


static func buy_wupgrade(player: Node, slot: int, index: int = -1, pick: Dictionary = {}) -> bool:
	if not can_buy_wupgrade(slot, index):
		return false
	var final_up: bool = wupgrade_is_final(slot, index)
	var shards: int = wupgrade_shard_cost(slot, index)
	GameManager.add_weapon_shards(-shards)
	if slot >= 0 and slot < GameManager.owned_weapons.size():
		EnchantDefs.record_shards_spent(GameManager.owned_weapons[slot], shards)
	var card: Dictionary = {"type": "final", "slot": slot} if final_up else {"type": "step", "slot": slot}
	if player != null and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
		player.apply_enchant_choice(card)
	else:
		var ench: Dictionary = slot_enchant(slot)
		if final_up:
			ench["final"] = true
		else:
			var ups: Array = ench.get("ups", [])
			ups.append(ups.size())
			ench["ups"] = ups
	grant_stat_pick(player, slot, pick)
	return true


static func wgroup_cost(slot: int) -> int:
	return EnchantDefs.group_cost(slot_enchant(slot))


static func wgroup_block_reason(slot: int, g: int) -> String:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty() or not WeaponTraits.is_trait(str(ench.get("id", ""))):
		return "Bu silahın geliştirmesi yok"
	if g < 0 or g >= EnchantDefs.groups_of(ench).size():
		return "Bilinmeyen geliştirme"
	if EnchantDefs.groups_taken(ench).has(g):
		return "Alındı"
	return shard_shortfall_reason(wgroup_cost(slot))


static func buy_wgroup(player: Node, slot: int, g: int) -> bool:
	if wgroup_block_reason(slot, g) != "":
		return false
	var shards: int = wgroup_cost(slot)
	GameManager.add_weapon_shards(-shards)
	EnchantDefs.record_shards_spent(GameManager.owned_weapons[slot], shards)
	if player != null and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
		player.apply_enchant_choice({"type": "wgroup", "slot": slot, "g": g})
	else:
		EnchantDefs.add_group(slot_enchant(slot), g)
	return true


static func wplus_count(slot: int) -> int:
	return EnchantDefs.plus_count(slot_enchant(slot))


static func wplus_block_reason(slot: int) -> String:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty():
		return "Bu silahın geliştirmesi yok"
	if not EnchantDefs.is_complete(ench):
		return "Önce 5. kademeyi tamamla"
	return shard_shortfall_reason(SHARD_COST_WPLUS)


static func can_buy_wplus(slot: int) -> bool:
	return wplus_block_reason(slot) == ""


static func buy_wplus(player: Node, slot: int, pick: Dictionary = {}) -> bool:
	if not can_buy_wplus(slot):
		return false
	GameManager.add_weapon_shards(-SHARD_COST_WPLUS)
	EnchantDefs.record_shards_spent(GameManager.owned_weapons[slot], SHARD_COST_WPLUS)
	if player != null and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
		player.apply_enchant_choice({"type": "plus", "slot": slot})
	else:
		var ench: Dictionary = slot_enchant(slot)
		ench["plus"] = EnchantDefs.plus_count(ench) + 1
	grant_stat_pick(player, slot, pick)
	return true


static func grant_stat_pick(player: Node, slot: int, pick: Dictionary = {}) -> void:
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty() or not EnchantDefs.pool_open(ench):
		return
	var id: String = str(ench.get("id", ""))
	var k: String = str(pick.get("k", ""))
	if k == "" or EnchantDefs.stat_left(ench, k) < EnchantDefs.pick_units(id, pick):
		var options: Array = EnchantDefs.roll_stat_options(ench)
		if options.is_empty():
			return
		pick = options[0]
	apply_stat_pick(player, slot, pick)


static func apply_stat_pick(player: Node, slot: int, pick: Dictionary) -> void:
	var choice: Dictionary = {"type": "wstat", "slot": slot, "k": str(pick.get("k", "")), "r": bool(pick.get("r", false))}
	if player != null and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
		player.apply_enchant_choice(choice)
		return
	var ench: Dictionary = slot_enchant(slot)
	if ench.is_empty():
		return
	var picks: Array = ench.get("picks", [])
	picks.append({"k": choice["k"], "r": choice["r"]})
	ench["picks"] = picks


static func active_combos() -> Array:
	return WeaponCombos.active(WeaponCombos.own_keys(GameManager.owned_weapons))


static func combo_level(n: int) -> int:
	return clampi(int(GameManager.combo_levels.get(str(n), 1)), 1, WeaponCombos.MAX_LEVEL)


static func combo_block_reason(n: int) -> String:
	if not active_combos().has(n):
		return "Bu kombo etkin değil"
	if combo_level(n) >= WeaponCombos.MAX_LEVEL:
		return "Kombo en üst seviyede"
	return shard_shortfall_reason(combo_cost(n))


static func combo_cost(n: int) -> int:
	return int(COMBO_LEVEL_COSTS.get(mini(combo_level(n) + 1, WeaponCombos.MAX_LEVEL), SHARD_COST_COMBO))


static func buy_combo(player: Node, n: int) -> bool:
	if combo_block_reason(n) != "":
		return false
	GameManager.add_weapon_shards(-combo_cost(n))
	GameManager.combo_levels[str(n)] = combo_level(n) + 1
	if player != null and is_instance_valid(player) and player.has_method("refresh_weapon_combos"):
		player.refresh_weapon_combos()
	return true


static func shield_keys() -> Array:
	return ShieldEnchantDefs.ENCHANT_KEYS


static func shield_block_reason(key: String) -> String:
	if not ShieldEnchantDefs.ENCHANT_KEYS.has(key):
		return "Bilinmeyen mana kalkanı"
	if GameManager.shield_enchant == key:
		return "Bu mana kalkanı sende"
	if GameManager.shield_enchant != "":
		return "Başka bir mana kalkanı türü seçildi"
	return shard_shortfall_reason(SHARD_COST_SHIELD)


static func can_buy_shield(key: String) -> bool:
	return shield_block_reason(key) == ""


static func buy_shield(player: Node, key: String) -> bool:
	if not can_buy_shield(key):
		return false
	GameManager.add_weapon_shards(-SHARD_COST_SHIELD)
	_apply_card(player, {"type": "shield_pick", "slot": -1, "id": key})
	return true


static func upgrade_lines() -> Array:
	if GameManager.shield_enchant == "":
		return []
	return (ShieldEnchantDefs.TYPES[GameManager.shield_enchant].get("upgrades", []) as Array)


static func upgrade_limit(index: int) -> int:
	var lines: Array = upgrade_lines()
	return int(lines[index].get("limit", 0)) if index >= 0 and index < lines.size() else 0


static func upgrade_count(index: int) -> int:
	return ShieldEnchantDefs.upgrade_count(index)


static func upgrade_block_reason(index: int) -> String:
	if GameManager.shield_enchant == "":
		return "Önce bir mana kalkanı türü al"
	var lines: Array = upgrade_lines()
	if index < 0 or index >= lines.size() or index >= GameManager.shield_enchant_ups.size():
		return "Bilinmeyen geliştirme"
	var limit: int = upgrade_limit(index)
	if limit > 0 and upgrade_count(index) >= limit:
		return Loc.t("Sınıra ulaşıldı (%d/%d)") % [upgrade_count(index), limit]
	return shard_shortfall_reason(SHARD_COST_UPGRADE)


static func can_buy_upgrade(index: int) -> bool:
	return upgrade_block_reason(index) == ""


static func buy_upgrade(player: Node, index: int) -> bool:
	if not can_buy_upgrade(index):
		return false
	GameManager.add_weapon_shards(-SHARD_COST_UPGRADE)
	_apply_card(player, {"type": "shield_up", "slot": -1, "index": index})
	return true


const SHIELD_TIERS := 4


static func shield_tier_lines() -> Array:
	var out: Array = []
	var lines: Array = upgrade_lines()
	for i in lines.size():
		if int((lines[i] as Dictionary).get("limit", 0)) > 0:
			out.append(i)
	return out


static func shield_tier_target(index: int, tier: int) -> int:
	var limit: int = upgrade_limit(index)
	return mini(limit, ceili(float(limit * tier) / float(SHIELD_TIERS)))


static func shield_tier() -> int:
	var lines: Array = shield_tier_lines()
	if lines.is_empty():
		return 0
	var t: int = 0
	for k in range(1, SHIELD_TIERS + 1):
		var ok: bool = true
		for i: int in lines:
			if upgrade_count(i) < shield_tier_target(i, k):
				ok = false
		if not ok:
			break
		t = k
	return t


static func shield_tier_steps(tier: int) -> Dictionary:
	var out: Dictionary = {}
	for i: int in shield_tier_lines():
		var n: int = maxi(0, shield_tier_target(i, tier) - upgrade_count(i))
		if n > 0:
			out[i] = n
	return out


static func shield_tier_cost() -> int:
	var n: int = 0
	for v: int in shield_tier_steps(shield_tier() + 1).values():
		n += v
	return n * SHARD_COST_UPGRADE


static func shield_tier_block_reason() -> String:
	if GameManager.shield_enchant == "":
		return "Önce bir mana kalkanı türü al"
	if shield_tier_lines().is_empty():
		return "Bu kalkanın kademesi yok"
	if shield_tier() >= SHIELD_TIERS:
		return Loc.t("Sınıra ulaşıldı (%d/%d)") % [SHIELD_TIERS, SHIELD_TIERS]
	return shard_shortfall_reason(shield_tier_cost())


static func buy_shield_tier(player: Node) -> bool:
	if shield_tier_block_reason() != "":
		return false
	var steps: Dictionary = shield_tier_steps(shield_tier() + 1)
	GameManager.add_weapon_shards(-shield_tier_cost())
	for i: int in steps:
		for _n in int(steps[i]):
			_apply_card(player, {"type": "shield_up", "slot": -1, "index": i})
	return true


static func shield_tier_gain(tier: int) -> Dictionary:
	var out: Dictionary = {}
	var lines: Array = upgrade_lines()
	for i: int in shield_tier_lines():
		var n: int = maxi(0, shield_tier_target(i, tier) - maxi(upgrade_count(i), shield_tier_target(i, tier - 1)))
		for k: String in lines[i]:
			if k == "limit":
				continue
			out[k] = float(out.get(k, 0.0)) + float(lines[i][k]) * float(n)
	return out


static func upgrade_effect_text(index: int) -> String:
	var lines: Array = upgrade_lines()
	if index < 0 or index >= lines.size():
		return ""
	var up: Dictionary = lines[index]
	var parts: Array = []
	if float(up.get("power", 0.0)) != 0.0:
		parts.append(Loc.t("%+d Mana Kalkanı") % int(round(float(up["power"]))))
	if float(up.get("regen", 0.0)) != 0.0:
		parts.append(Loc.t("%s Yenilenme/sn") % _signed(float(up["regen"]) * GameManager.SHIELD_REGEN_SPEED_MULT))
	if float(up.get("absorption", 0.0)) != 0.0:
		parts.append(Loc.t("%+d%% Soğurma") % int(round(float(up["absorption"]) * 100.0)))
	if float(up.get("delay", 0.0)) != 0.0:
		parts.append(Loc.t("%s sn Bekleme") % _signed(float(up["delay"])))
	return "\n".join(parts)


static func upgrade_effect_icons(index: int) -> Array:
	var lines: Array = upgrade_lines()
	if index < 0 or index >= lines.size():
		return []
	var up: Dictionary = lines[index]
	var out: Array = []
	for pair in [["power", "shield_amount"], ["regen", "shield_regen"], ["absorption", "shield_protection"], ["delay", "cooldown_reduction"]]:
		if float(up.get(pair[0], 0.0)) != 0.0:
			out.append(pair[1])
	return out


static func shield_summary(key: String) -> String:
	var d: Dictionary = ShieldEnchantDefs.TYPES.get(key, {})
	if d.is_empty():
		return ""
	return Loc.t("%d mana kalkanı · %%%d soğurma · %s/sn") % [int(round(float(d["power"]))), int(round(float(d["absorption"]) * 100.0)), type_regen_text(d)]


static func type_regen_text(type_def: Dictionary) -> String:
	return _num(float(type_def["regen"]) * GameManager.SHIELD_REGEN_SPEED_MULT)


static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else ("%.1f" % v)


static func _signed(v: float) -> String:
	return ("+" if v > 0.0 else "") + _num(v)


static func _apply_card(player: Node, card: Dictionary) -> void:
	if player != null and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
		player.apply_enchant_choice(card)
	else:
		ShieldEnchantDefs.apply(card)
