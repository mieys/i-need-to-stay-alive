extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const Logic := preload("res://scripts/weapon_shop_logic.gd")
const EnchantGlowS := preload("res://scripts/enchant_weapon_glow.gd")
const MerchantShopScript := preload("res://scripts/merchant_shop_screen.gd")
const WeaponScript := preload("res://scripts/weapon.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const Affinity := preload("res://scripts/build_affinity.gd")
const WeaponCombos := preload("res://scripts/weapon_combos.gd")
const ComboText := preload("res://scripts/weapon_combo_text.gd")


const ARMS_COUNT := 4
const ARMS_SPLIT := {"weapon": 2, "shield": 2}
const ITEM_COUNT := 3
const UPGRADE_COUNT := 3
const BAN_LIMIT := 3
const MARKET_SECONDS := 25.0
const SECTIONS := ["items", "arms", "upgrades"]
const SECTION_KINDS := {"arms": ["weapon", "shield"], "items": ["legendary"], "upgrades": ["wgroup", "combo", "upgrade", "stier"]}
const SECTION_SIZE := {"arms": ARMS_COUNT, "items": ITEM_COUNT, "upgrades": UPGRADE_COUNT}
const KIND_WEIGHTS := {"weapon": 1.0, "shield": 0.6, "part": 1.2, "epic": 1.0, "legendary": 0.7, "wupgrade": 1.5, "wgroup": 1.0, "combo": 1.0, "upgrade": 1.0, "stier": 1.0}
const KIND_REPEAT_MULT := 0.5
const SORT_ORDER := {"weapon": 0, "wupgrade": 1, "wplus": 1, "wgroup": 1, "combo": 2, "shield": 2, "upgrade": 3, "stier": 3, "item": 4}

const TAG_WEAPON := Color("#e8a05a")
const TAG_SHIELD := Color("#8ecdf0")
const ROMAN := ["I", "II", "III", "IV", "V"]
const ITEM_STAT_ICON := {
	"max_health": "max_health", "damage_bonus": "damage", "item_fire_rate_percent": "fire_rate", "heal_shield_power": "heal_power",
	"item_shield_power_flat": "shield_amount", "item_shield_regen_flat": "shield_regen", "item_shield_regen_percent": "shield_regen",
	"item_health_regen": "health_regen", "lifesteal_percent": "lifesteal", "luck": "luck", "exp_gain_percent": "exp_gain",
	"item_speed_percent": "speed", "dodge_chance": "dodge", "cooldown_reduction_percent": "cooldown_reduction",
	"shield_pen_percent": "shield_pen_percent", "crit_chance_bonus": "crit_chance", "item_crit_damage_bonus": "crit_damage",
	"shield_protection_bonus": "shield_protection",
}


static func reroll_cost(rerolls_done: int) -> int:
	return MerchantShopScript.reroll_cost(rerolls_done)


static func offer_id(e: Dictionary) -> String:
	match str(e.get("type", "")):
		"wupgrade":
			return "wupgrade|%s|%d" % [_wkey(e), int(e.get("index", -1))]
		"wplus":
			return "wplus|%s" % _wkey(e)
		"wgroup":
			return "wgroup|%s|%d" % [_wkey(e), int(e.get("g", -1))]
		"stier":
			return "stier|%s" % str(e.get("stype", GameManager.shield_enchant))
		"upgrade":
			return "upgrade|%s|%d" % [str(e.get("stype", GameManager.shield_enchant)), int(e.get("index", -1))]
		"combo":
			return "combo|%d" % int(e.get("n", 0))
	return "%s|%s" % [e.get("type", ""), e.get("key", "")]


static func _wkey(e: Dictionary) -> String:
	if e.has("wkey"):
		return str(e["wkey"])
	var slot: int = int(e.get("slot", -1))
	if slot >= 0 and slot < GameManager.owned_weapons.size():
		return str((GameManager.owned_weapons[slot] as Dictionary).get("key", ""))
	return ""


static func _slot_of(wkey: String) -> int:
	for i in GameManager.owned_weapons.size():
		if str((GameManager.owned_weapons[i] as Dictionary).get("key", "")) == wkey:
			return i
	return -1


static func stat_opts(e: Dictionary) -> Array:
	if not str(e.get("type", "")) in ["wupgrade", "wplus"]:
		return []
	var slot: int = _slot_of(_wkey(e))
	var ench: Dictionary = Logic.slot_enchant(slot) if slot >= 0 else {}
	if ench.is_empty() or not EnchantDefs.pool_open(ench):
		e.erase("opts")
		e.erase("sel")
		return []
	e.erase("opts")
	e.erase("opts_id")
	return EnchantDefs.all_stat_options(ench)


static func opt_open(e: Dictionary, i: int) -> bool:
	var opts: Array = stat_opts(e)
	if i < 0 or i >= opts.size():
		return false
	var ench: Dictionary = Logic.slot_enchant(_slot_of(_wkey(e)))
	var o: Dictionary = opts[i]
	return EnchantDefs.stat_left(ench, str(o.get("k", ""))) >= EnchantDefs.pick_units(str(ench.get("id", "")), o)


static func chosen_opt(e: Dictionary) -> Dictionary:
	var opts: Array = stat_opts(e)
	var i: int = int(e.get("sel", -1))
	return opts[i] if opt_open(e, i) else {}


static func needs_choice(e: Dictionary) -> bool:
	return not stat_opts(e).is_empty() and chosen_opt(e).is_empty()


static func choose_opt(e: Dictionary, i: int) -> bool:
	if not opt_open(e, i) or bool(e.get("sold", false)):
		return false
	e["sel"] = i
	return true


static func upgrade_offers(player: Node) -> Array:
	var all: Dictionary = candidates(player)
	var out: Array = []
	for k: String in SECTION_KINDS["upgrades"]:
		out.append_array(all[k])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _offer_less(a, b))
	return out


static func upgrade_ident(e: Dictionary) -> String:
	match str(e.get("type", "")):
		"wupgrade", "wplus":
			return "w|" + _wkey(e)
		"wgroup":
			return "g|%s|%d" % [_wkey(e), int(e.get("g", -1))]
		"stier":
			return "s|" + str(e.get("stype", GameManager.shield_enchant))
		"upgrade":
			return "u|%s|%d" % [str(e.get("stype", GameManager.shield_enchant)), int(e.get("index", -1))]
		"combo":
			return "c|%d" % int(e.get("n", 0))
	return ""


static func section_of(e: Dictionary) -> String:
	var t: String = str(e.get("type", ""))
	if t in ["wupgrade", "wplus", "wgroup", "upgrade", "stier", "combo"]:
		return "upgrades"
	return "arms" if t in ["weapon", "shield"] else "items"


static func is_banned(e: Dictionary) -> bool:
	return GameManager.market_banned.has(offer_id(e))


static func bans_left() -> int:
	return maxi(0, BAN_LIMIT - GameManager.market_banned.size())


static func ban(e: Dictionary) -> bool:
	if bans_left() <= 0 or is_banned(e) or bool(e.get("sold", false)):
		return false
	GameManager.market_banned.append(offer_id(e))
	set_saved(e, false)
	return true


static func is_saved(e: Dictionary) -> bool:
	var id: String = offer_id(e)
	return GameManager.market_saved.any(func(s: Dictionary) -> bool: return offer_id(s) == id)


static func saved_part_targets() -> Dictionary:
	var out: Dictionary = {}
	for s: Dictionary in GameManager.market_saved:
		if str(s.get("type", "")) != "item":
			continue
		var top: String = str(s.get("key", ""))
		var stack: Array = Items.recipe(top).duplicate()
		while not stack.is_empty():
			var p: String = str(stack.pop_back())
			if not out.has(p) and not Items.owns(GameManager.owned_items, p):
				out[p] = top
			stack.append_array(Items.recipe(p))
	return out


static func set_saved(e: Dictionary, on: bool) -> void:
	var id: String = offer_id(e)
	GameManager.market_saved = GameManager.market_saved.filter(func(s: Dictionary) -> bool: return offer_id(s) != id)
	if on and not bool(e.get("sold", false)):
		var c: Dictionary = e.duplicate(true)
		c.erase("sold")
		c.erase("sel")
		if c["type"] in ["wupgrade", "wplus"]:
			c["wkey"] = _wkey(e)
		elif c["type"] == "upgrade":
			c["stype"] = str(e.get("stype", GameManager.shield_enchant))
		GameManager.market_saved.append(c)


static func still_valid(e: Dictionary) -> bool:
	match str(e.get("type", "")):
		"weapon":
			return not GameManager.owns_weapon(str(e["key"]))
		"shield":
			return GameManager.shield_enchant == ""
		"wupgrade", "wplus":
			var slot: int = _slot_of(_wkey(e))
			if slot < 0:
				return false
			e["slot"] = slot
			var done: bool = EnchantDefs.is_complete(Logic.slot_enchant(slot))
			if e["type"] == "wplus":
				return done
			return not done and not Logic.wupgrade_taken(slot, int(e["index"]))
		"wgroup":
			var gs: int = _slot_of(_wkey(e))
			if gs < 0:
				return false
			e["slot"] = gs
			return not EnchantDefs.groups_taken(Logic.slot_enchant(gs)).has(int(e.get("g", -1)))
		"stier":
			return str(e.get("stype", "")) == GameManager.shield_enchant and Logic.shield_tier() < Logic.SHIELD_TIERS
		"combo":
			return Logic.active_combos().has(int(e.get("n", 0))) and Logic.combo_level(int(e.get("n", 0))) < WeaponCombos.MAX_LEVEL
		"upgrade":
			if str(e.get("stype", "")) != GameManager.shield_enchant:
				return false
			var lim: int = Logic.upgrade_limit(int(e["index"]))
			return lim <= 0 or Logic.upgrade_count(int(e["index"])) < lim
		"item":
			var key: String = str(e["key"])
			if not Items.DEFS.has(key):
				return false
			if Items.kademe(key) >= Items.KADEME_EPIK:
				return not Items.owns(GameManager.owned_items, key)
			return Items.part_copies(key, GameManager.owned_items) < Items.PART_MAX_COPIES
	return false


static func candidates(player: Node) -> Dictionary:
	var out: Dictionary = {}
	for k: String in KIND_WEIGHTS:
		out[k] = []
	if GameManager.owned_weapons.size() < Logic.max_weapons(player):
		for key: String in Logic.weapon_keys():
			if not GameManager.owns_weapon(key):
				(out["weapon"] as Array).append({"type": "weapon", "key": key})
	for slot in GameManager.owned_weapons.size():
		if Logic.slot_enchant(slot).is_empty():
			continue
		var wkey: String = str((GameManager.owned_weapons[slot] as Dictionary).get("key", ""))
		var ench: Dictionary = Logic.slot_enchant(slot)
		if not EnchantDefs.uses_groups(ench):
			continue
		var taken: Array = EnchantDefs.groups_taken(ench)
		for g in EnchantDefs.groups_of(ench).size():
			if not taken.has(g):
				(out["wgroup"] as Array).append({"type": "wgroup", "slot": slot, "g": g, "wkey": wkey})
	for cn in Logic.active_combos():
		if Logic.combo_level(int(cn)) < WeaponCombos.MAX_LEVEL:
			(out["combo"] as Array).append({"type": "combo", "n": int(cn)})
	if GameManager.shield_enchant == "":
		for key: String in Logic.shield_keys():
			(out["shield"] as Array).append({"type": "shield", "key": key})
	else:
		for i in Logic.upgrade_lines().size():
			if Logic.upgrade_limit(i) <= 0:
				(out["upgrade"] as Array).append({"type": "upgrade", "index": i, "stype": GameManager.shield_enchant})
		if not Logic.shield_tier_lines().is_empty() and Logic.shield_tier() < Logic.SHIELD_TIERS:
			(out["stier"] as Array).append({"type": "stier", "stype": GameManager.shield_enchant})
	var slots: int = int(player.call("get_max_item_slots")) if player and player.has_method("get_max_item_slots") else 1
	for key: String in Items.KEYS:
		if not Items.is_available(key, GameManager.selected_char_id):
			continue
		if Items.purchase_block_reason(key, GameManager.owned_items, slots) != "":
			continue
		var bucket: String = ["part", "epic", "legendary"][Items.kademe(key) - 1]
		(out[bucket] as Array).append({"type": "item", "key": key})
	return out


static func roll_section(player: Node, section: String, keep: Dictionary = {}, exclude: Array = []) -> Array:
	if section == "upgrades":
		return upgrade_offers(player)
	var size: int = int(SECTION_SIZE[section])
	var all: Dictionary = candidates(player)
	var kept_ids: Array = keep.values().map(func(e: Dictionary) -> String: return offer_id(e))
	var pools: Dictionary = {}
	var total: int = 0
	var excluded: int = 0
	for k: String in SECTION_KINDS[section]:
		pools[k] = (all[k] as Array).filter(func(e: Dictionary) -> bool: return not is_banned(e) and not kept_ids.has(offer_id(e)))
		total += (pools[k] as Array).size()
		excluded += (pools[k] as Array).filter(func(e: Dictionary) -> bool: return exclude.has(offer_id(e))).size()
	var need: int = maxi(0, size - keep.size())
	if total - excluded >= need:
		for k: String in pools:
			pools[k] = (pools[k] as Array).filter(func(e: Dictionary) -> bool: return not exclude.has(offer_id(e)))
	var prof: Dictionary = Affinity.profile(player)
	var picked: Array = _split_pick(pools, need, keep.values(), prof) if section == "arms" else _weighted_pick(pools, need, keep.values(), prof)
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _offer_less(a, b))
	var out: Array = []
	for i in size:
		if keep.has(i):
			out.append(keep[i])
		elif not picked.is_empty():
			out.append(picked.pop_front())
	return out


static func _weighted_pick(pools: Dictionary, count: int, kept: Array, prof: Dictionary = {}) -> Array:
	var weights: Dictionary = KIND_WEIGHTS.duplicate()
	var used_w: Array = kept.filter(func(e: Dictionary) -> bool: return e.has("wkey")).map(func(e: Dictionary) -> String: return str(e["wkey"]))
	var deferred: Array = []
	if pools.has("wupgrade"):
		var wp: Array = pools["wupgrade"]
		deferred = wp.filter(func(e: Dictionary) -> bool: return used_w.has(str(e.get("wkey", ""))))
		pools["wupgrade"] = wp.filter(func(e: Dictionary) -> bool: return not used_w.has(str(e.get("wkey", ""))))
	var picked: Array = []
	while picked.size() < count:
		var sum: float = 0.0
		for k: String in pools:
			if not (pools[k] as Array).is_empty():
				sum += float(weights[k])
		if sum <= 0.0:
			break
		var r: float = randf() * sum
		var kind: String = ""
		for k: String in pools:
			if (pools[k] as Array).is_empty():
				continue
			r -= float(weights[k])
			kind = k
			if r <= 0.0:
				break
		var pool: Array = pools[kind]
		var pi: int = randi() % pool.size()
		if not prof.is_empty() and picked.size() < count - Affinity.EXPLORE_PICKS:
			pi = Affinity.pick_index(pool.map(func(e: Dictionary) -> float: return Affinity.weight_of(Affinity.offer_fit(prof, e))))
		var got: Dictionary = pool.pop_at(pi)
		picked.append(got)
		weights[kind] = float(weights[kind]) * KIND_REPEAT_MULT
		if kind == "wupgrade":
			deferred.append_array(pool.filter(func(e: Dictionary) -> bool: return str(e.get("wkey", "")) == str(got.get("wkey", ""))))
			pools[kind] = pool.filter(func(e: Dictionary) -> bool: return str(e.get("wkey", "")) != str(got.get("wkey", "")))
	deferred.shuffle()
	while picked.size() < count and not deferred.is_empty():
		picked.append(deferred.pop_back())
	return picked


static func _split_pick(pools: Dictionary, count: int, kept: Array, prof: Dictionary = {}) -> Array:
	var picked: Array = []
	for k: String in ARMS_SPLIT:
		if not pools.has(k):
			continue
		var have: int = kept.filter(func(e: Dictionary) -> bool: return str(e.get("type", "")) == k).size()
		var want: int = clampi(int(ARMS_SPLIT[k]) - have, 0, count - picked.size())
		if want > 0:
			picked.append_array(_weighted_pick({k: pools[k]}, want, kept, prof))
	if picked.size() < count:
		picked.append_array(_weighted_pick(pools, count - picked.size(), kept, prof))
	return picked


static func open_offers(player: Node) -> Dictionary:
	GameManager.market_saved = GameManager.market_saved.filter(func(s: Dictionary) -> bool: return still_valid(s))
	var out: Dictionary = {}
	for section: String in SECTIONS:
		var keep: Dictionary = {}
		for s: Dictionary in GameManager.market_saved:
			if section_of(s) == section and keep.size() < int(SECTION_SIZE[section]):
				var e: Dictionary = s.duplicate(true)
				still_valid(e)
				keep[keep.size()] = e
		out[section] = roll_section(player, section, keep)
	return out


static func reroll(player: Node, cur: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for section: String in SECTIONS:
		var keep: Dictionary = {}
		var old: Array = cur.get(section, [])
		for i in old.size():
			var e: Dictionary = old[i]
			if is_saved(e) and not bool(e.get("sold", false)):
				keep[i] = e
		out[section] = roll_section(player, section, keep, old.map(func(e: Dictionary) -> String: return offer_id(e)))
	return out


static func replace_at(player: Node, cur: Dictionary, section: String, index: int) -> Array:
	var old: Array = cur.get(section, [])
	var keep: Dictionary = {}
	for i in old.size():
		if i != index:
			keep[i] = old[i]
	return roll_section(player, section, keep, old.map(func(e: Dictionary) -> String: return offer_id(e)))


static func any_buyable(player: Node, offers: Dictionary) -> bool:
	for section: String in SECTIONS:
		for e: Dictionary in offers.get(section, []):
			if block_reason(player, e) == "":
				return true
	return false


static func _offer_less(a: Dictionary, b: Dictionary) -> bool:
	var oa: int = int(SORT_ORDER.get(a["type"], 9))
	var ob: int = int(SORT_ORDER.get(b["type"], 9))
	if oa != ob:
		return oa < ob
	if a["type"] == "item":
		var ka: int = Items.kademe(str(a["key"]))
		var kb: int = Items.kademe(str(b["key"]))
		if ka != kb:
			return ka < kb
		return price(a) < price(b)
	return int(a.get("slot", 0)) < int(b.get("slot", 0))


static func price(e: Dictionary) -> int:
	if str(e.get("type", "")) != "item":
		return 0
	return GameManager.apply_shop_discount(int(Items.plan_purchase(str(e["key"]), GameManager.owned_items).get("cost", 0)))


static func full_price(e: Dictionary) -> int:
	if str(e.get("type", "")) != "item":
		return 0
	var plan: Dictionary = Items.plan_purchase(str(e["key"]), GameManager.owned_items)
	var full: int = GameManager.apply_shop_discount(int(plan.get("full", 0)))
	return full if full > price(e) else 0


static func shards(e: Dictionary) -> int:
	match str(e.get("type", "")):
		"weapon":
			return Logic.weapon_shard_cost()
		"wupgrade":
			return Logic.wupgrade_shard_cost(int(e["slot"]), int(e["index"]))
		"wplus":
			return Logic.SHARD_COST_WPLUS
		"wgroup":
			return Logic.wgroup_cost(int(e["slot"]))
		"stier":
			return Logic.shield_tier_cost()
		"combo":
			return Logic.combo_cost(int(e.get("n", 0)))
		"shield":
			return Logic.SHARD_COST_SHIELD
		"upgrade":
			return Logic.SHARD_COST_UPGRADE
	return 0


static func block_reason(player: Node, e: Dictionary) -> String:
	if bool(e.get("sold", false)):
		return "Alındı"
	var r: String = ""
	match str(e.get("type", "")):
		"weapon":
			r = Logic.weapon_block_reason(player, str(e["key"]))
		"wupgrade":
			r = Logic.wupgrade_block_reason(int(e["slot"]), int(e["index"]))
		"wplus":
			r = Logic.wplus_block_reason(int(e["slot"]))
		"wgroup":
			r = Logic.wgroup_block_reason(int(e["slot"]), int(e.get("g", -1)))
		"stier":
			r = Logic.shield_tier_block_reason()
		"shield":
			r = Logic.shield_block_reason(str(e["key"]))
		"upgrade":
			r = Logic.upgrade_block_reason(int(e["index"]))
		"combo":
			r = Logic.combo_block_reason(int(e.get("n", 0)))
		"item":
			var slots: int = int(player.call("get_max_item_slots")) if player and player.has_method("get_max_item_slots") else 1
			r = Items.purchase_block_reason(str(e["key"]), GameManager.owned_items, slots)
	if r == "" and GameManager.gold < price(e):
		r = Loc.t("%d altın eksik") % (price(e) - GameManager.gold)
	return r


static func buy(player: Node, e: Dictionary) -> bool:
	if block_reason(player, e) != "":
		return false
	var ok: bool = false
	match str(e.get("type", "")):
		"weapon":
			ok = Logic.buy_weapon(player, str(e["key"]))
		"wupgrade", "wplus":
			if needs_choice(e):
				return false
			var pick: Dictionary = chosen_opt(e)
			if e["type"] == "wplus":
				ok = Logic.buy_wplus(player, int(e["slot"]), pick)
			else:
				ok = Logic.buy_wupgrade(player, int(e["slot"]), int(e["index"]), pick)
		"wgroup":
			ok = Logic.buy_wgroup(player, int(e["slot"]), int(e.get("g", -1)))
		"stier":
			ok = Logic.buy_shield_tier(player)
		"shield":
			ok = Logic.buy_shield(player, str(e["key"]))
		"upgrade":
			ok = Logic.buy_upgrade(player, int(e["index"]))
		"combo":
			ok = Logic.buy_combo(player, int(e.get("n", 0)))
		"item":
			var key: String = str(e["key"])
			var cost: int = price(e)
			var plan: Dictionary = Items.plan_purchase(key, GameManager.owned_items)
			if player and player.has_method("acquire_item") and player.acquire_item(key, plan, cost):
				GameManager.spend_shop_gold(cost)
				ok = true
	if ok:
		set_saved(e, false)
		if section_of(e) == "upgrades":
			e.erase("sel")
		else:
			e["sold"] = true
	return ok


static func describe(e: Dictionary, player: Node = null) -> Dictionary:
	var d: Dictionary = _describe_raw(e, player)
	var lines: Array = d["lines"]
	var icons: Array = d.get("icons", [])
	icons.resize(lines.size())
	for n in icons.size():
		icons[n] = "" if icons[n] == null else str(icons[n])
	d["icons"] = icons
	return d


static func _describe_raw(e: Dictionary, player: Node) -> Dictionary:
	var d: Dictionary = {"tag": "", "tag_col": Color.WHITE, "name": "", "sub": "", "lines": [], "icons": [], "tex": null, "wtier": 0}
	match str(e.get("type", "")):
		"weapon":
			var key: String = str(e["key"])
			d["tag"] = "SİLAH"
			d["kind"] = "SİLAH"
			d["tag_col"] = TAG_WEAPON
			d["name"] = WeaponCatalog.display_name(key)
			d["sub"] = Loc.t("Silah yuvası %d/%d") % [GameManager.owned_weapons.size() + 1, Logic.max_weapons(player)]
			d["lines"] = _trait_lines(key)
			d["tex"] = WeaponCatalog.icon(key)
			d["wtier"] = 1
		"wupgrade", "wplus":
			var slot: int = int(e["slot"])
			var key: String = str((GameManager.owned_weapons[slot] as Dictionary).get("key", "")) if slot < GameManager.owned_weapons.size() else ""
			var plus: bool = e["type"] == "wplus"
			var now_t: int = _slot_tier(slot)
			var lines: Array = []
			var icons: Array = []
			var next_t: int = now_t
			var pool_open: bool = EnchantDefs.pool_open(Logic.slot_enchant(slot))
			if plus:
				var p0: int = 5 + Logic.wplus_count(slot)
				d["sub"] = Loc.t("Güçlendirme +%d") % (Logic.wplus_count(slot) + 1)
				d["row_sub"] = _tier_gain_text(key, p0, p0 + 1)
				_add_tier_gain(lines, icons, key, p0, p0 + 1)
				d["row_badge"] = "+%d" % (Logic.wplus_count(slot) + 1)
				next_t = 5
			else:
				next_t = 5 if Logic.wupgrade_is_final(slot) else mini(4, now_t + 1)
				d["sub"] = Loc.t("Kademe %s → %s") % [ROMAN[now_t - 1], ROMAN[next_t - 1]]
				d["row_sub"] = _tier_gain_text(key, now_t, next_t)
				d["row_badge"] = "%s → %s" % [ROMAN[now_t - 1], ROMAN[next_t - 1]]
				if next_t != now_t:
					_add_tier_gain(lines, icons, key, now_t, next_t)
			if not pool_open:
				lines.append(Loc.t("Geliştirmelerin hepsi tavanda; yalnız kademe kazancı."))
				icons.append("")
			d["tag"] = "SİLAH GELİŞTİRME"
			d["tag_col"] = TAG_WEAPON
			d["name"] = WeaponCatalog.display_name(key)
			d["lines"] = lines
			d["icons"] = icons
			d["tex"] = WeaponCatalog.icon(key)
			d["wtier"] = next_t
		"wgroup":
			var gslot: int = int(e.get("slot", -1))
			var gkey: String = str((GameManager.owned_weapons[gslot] as Dictionary).get("key", "")) if gslot >= 0 and gslot < GameManager.owned_weapons.size() else ""
			var gench: Dictionary = Logic.slot_enchant(gslot)
			var gid: String = str(gench.get("id", ""))
			var g: int = int(e.get("g", -1))
			var groups: Array = EnchantDefs.groups_of(gench)
			var glines: Array = []
			var gicons: Array = []
			var gnames: Array = []
			if g >= 0 and g < groups.size():
				for k in groups[g]:
					var sd: Dictionary = EnchantDefs.WeaponTraits.stat_def(gid, str(k))
					if sd.is_empty():
						continue
					gnames.append(Loc.t(str(sd["name"])))
					glines.append(Loc.t(str(sd["text"])))
					gicons.append("")
			var t0: int = EnchantDefs.group_stat_tier(gench)
			var after: Dictionary = gench.duplicate(true)
			if g >= 0:
				EnchantDefs.add_group(after, g)
			var t1: int = EnchantDefs.group_stat_tier(after)
			if t1 > t0:
				_add_tier_gain(glines, gicons, gkey, t0, t1)
				d["tier_gain"] = _tier_gain_text(gkey, t0, t1)
			d["tag"] = "SİLAH GELİŞTİRME"
			d["tag_col"] = TAG_WEAPON
			d["name"] = WeaponCatalog.display_name(gkey)
			d["sub"] = " + ".join(gnames)
			d["row_sub"] = d["sub"]
			d["row_badge"] = "%d/%d" % [EnchantDefs.groups_taken(gench).size() + 1, groups.size()]
			d["lines"] = glines
			d["icons"] = gicons
			d["tex"] = WeaponCatalog.icon(gkey)
			d["wtier"] = EnchantGlowS.tier_for(after)
		"stier":
			var sst: String = GameManager.shield_enchant
			var nt: int = mini(Logic.shield_tier() + 1, Logic.SHIELD_TIERS)
			d["tag"] = "KALKAN GELİŞTİRME"
			d["tag_col"] = TAG_SHIELD
			d["name"] = ShieldEnchantDefs.type_name(sst)
			d["sub"] = Loc.t("Kademe %d/%d") % [nt, Logic.SHIELD_TIERS]
			d["row_sub"] = d["sub"]
			d["row_badge"] = "%d/%d" % [nt, Logic.SHIELD_TIERS]
			var sl: Array = []
			var si: Array = []
			var gain: Dictionary = Logic.shield_tier_gain(nt)
			for k: String in gain:
				match k:
					"power":
						sl.append(Loc.t("+%d Mana Kalkanı") % roundi(float(gain[k])))
						si.append("shield_amount")
					"regen":
						sl.append(Loc.t("+%s Yenilenme/sn") % str(snappedf(float(gain[k]), 0.1)))
						si.append("shield_regen")
					"absorption":
						sl.append(Loc.t("+%%%s Soğurma") % str(snappedf(float(gain[k]) * 100.0, 0.1)))
						si.append("shield_protection")
					"delay":
						sl.append(Loc.t("%s sn yenilenme beklemesi") % str(snappedf(float(gain[k]), 0.01)))
						si.append("")
			d["lines"] = sl
			d["icons"] = si
			d["tex"] = load(str(ShieldEnchantDefs.ICONS.get(sst, "")))
		"shield":
			var key: String = str(e["key"])
			d["tag"] = "MANA KALKANI"
			d["kind"] = "MANA KALKANI"
			d["tag_col"] = TAG_SHIELD
			d["name"] = ShieldEnchantDefs.type_name(key)
			d["sub"] = "Standart kalkanın yerine geçer"
			var td: Dictionary = ShieldEnchantDefs.TYPES.get(key, {})
			if not td.is_empty():
				d["lines"] = [Loc.t("%+d Mana Kalkanı") % int(round(float(td["power"]))),
					Loc.t("%+d%% Soğurma") % int(round(float(td["absorption"]) * 100.0)),
					Loc.t("%s Yenilenme/sn") % ("+" + Logic.type_regen_text(td))]
				d["icons"] = ["shield_amount", "shield_protection", "shield_regen"]
			if str(td.get("desc", "")) != "":
				d["lines"].append(str(td["desc"]))
			d["tex"] = load(str(ShieldEnchantDefs.ICONS.get(key, "")))
		"upgrade":
			var st: String = GameManager.shield_enchant
			var i: int = int(e["index"])
			var lim: int = Logic.upgrade_limit(i)
			d["tag"] = "KALKAN GELİŞTİRME"
			d["tag_col"] = TAG_SHIELD
			d["name"] = ShieldEnchantDefs.type_name(st)
			d["sub"] = Loc.t("Geliştirme %d · %s") % [i + 1, (Loc.t("%d/%d alındı") % [Logic.upgrade_count(i), lim]) if lim > 0 else (Loc.t("%d kez alındı") % Logic.upgrade_count(i))]
			d["lines"] = Array(Logic.upgrade_effect_text(i).split("\n"))
			d["icons"] = Array(Logic.upgrade_effect_icons(i))
			d["row_sub"] = ", ".join(d["lines"])
			d["row_badge"] = ("%d/%d" % [Logic.upgrade_count(i) + 1, lim]) if lim > 0 else ("%d." % (Logic.upgrade_count(i) + 1))
			d["tex"] = load(str(ShieldEnchantDefs.ICONS.get(st, "")))
		"combo":
			var cn: int = int(e.get("n", 0))
			var row: Dictionary = WeaponCombos.row(cn)
			var lv: int = Logic.combo_level(cn)
			var nx: int = mini(WeaponCombos.MAX_LEVEL, lv + 1)
			d["tag"] = "KOMBO GELİŞTİRME"
			d["tag_col"] = TAG_WEAPON
			d["name"] = Loc.t(str(row.get("name", "")))
			d["sub"] = Loc.t("Seviye %d → %d") % [lv, nx]
			d["row_sub"] = d["name"]
			d["row_badge"] = Loc.t("Sv%d → Sv%d") % [lv, nx]
			var lines: Array = [Loc.t(ComboText.desc(cn)), Loc.t("Hasar, yüzde, süre ve birimler taban değerin yarısı kadar artar.")]
			var l3: String = str(WeaponCombos.spec(cn).get("lvl3", ""))
			if nx >= WeaponCombos.MAX_LEVEL and l3 == "count":
				lines.append(Loc.t("Sv3: +1 adet."))
			elif nx >= WeaponCombos.MAX_LEVEL and l3 == "chance":
				lines.append(Loc.t("Sv3: ihtimal 1,5 kat."))
			d["lines"] = lines
			d["icons"] = []
			d["tex"] = WeaponCatalog.icon(str(row.get("a", "")))
			d["wtier"] = 1
		"item":
			var key: String = str(e["key"])
			var kd: int = Items.kademe(key)
			d["tag"] = ["PARÇA", "EPİK", "EFSANEVİ"][kd - 1]
			d["kind"] = "EŞYA"
			d["tag_col"] = [Color("#c39a64"), Color("#6f9df2"), Color("#b98af2")][kd - 1]
			d["name"] = Items.item_name(key)
			d["sub"] = _item_sub(key)
			d["lines"] = _item_lines(key)
			d["icons"] = _item_icons(key)
			d["tex"] = Items.icon(key)
	return d


static func _slot_tier(slot: int) -> int:
	var ench: Dictionary = Logic.slot_enchant(slot)
	if ench.is_empty():
		return 1
	if EnchantDefs.is_complete(ench):
		return 5
	return mini(4, 1 + (EnchantDefs.upgrades_taken(ench) as Array).size())


static func base_ap_pct(key: String) -> int:
	return WeaponCatalog.base_ap_pct(key)


static func tier_gain_lines(key: String, t0: int, t1: int) -> Array:
	var spd: int = roundi((WeaponScript.tier_fire_rate_mult(t0) / WeaponScript.tier_fire_rate_mult(t1) - 1.0) * 100.0)
	var base: int = base_ap_pct(key)
	var ap: String = ""
	if base > 0:
		ap = "%s » %s %s" % [Loc.t("%%%d") % WeaponScript.tier_ap_pct(key, t0),
			Loc.t("%%%d") % WeaponScript.tier_ap_pct(key, t1), Loc.t("güç")]
	else:
		var dmg: int = roundi((WeaponScript.tier_damage_mult(t1) / WeaponScript.tier_damage_mult(t0) - 1.0) * 100.0)
		ap = Loc.t("+%%%s %s") % [str(dmg), Loc.t("hasar")]
	return [ap, Loc.t("+%%%s %s") % [str(spd), Loc.t("silah hızı")]]


static func _tier_gain_text(key: String, t0: int, t1: int) -> String:
	return ", ".join(tier_gain_lines(key, t0, t1))


static func _add_tier_gain(lines: Array, icons: Array, key: String, t0: int, t1: int) -> void:
	lines.append_array(tier_gain_lines(key, t0, t1))
	icons.append("damage")
	icons.append("fire_rate")


static func _trait_lines(key: String) -> Array:
	var out: Array = []
	for part in WeaponCatalog.trait_text(key).split(" · "):
		if part.strip_edges() != "":
			out.append(part.strip_edges())
	return out


static func _item_sub(key: String) -> String:
	var plan: Dictionary = Items.plan_purchase(key, GameManager.owned_items)
	var cons: Array = plan.get("consume", [])
	if not cons.is_empty():
		var names: Array = []
		for idx in cons:
			var n: String = Items.item_name(str((GameManager.owned_items[int(idx)] as Dictionary).get("key", "")))
			if not names.has(n):
				names.append(n)
		return Loc.t("Tarif: %s sende") % ", ".join(names)
	if Items.kademe(key) == Items.KADEME_PARCA and Items.part_copies(key, GameManager.owned_items) > 0:
		return Loc.t("%d. kopya · fiyat +%%%d") % [Items.part_copies(key, GameManager.owned_items) + 1,
			roundi((Items.repeat_mult(key, GameManager.owned_items) - 1.0) * 100.0)]
	return ""


static func _item_lines(key: String) -> Array:
	var lines: Array = []
	for ln in Items.describe(key).split("\n"):
		if ln.begins_with(Loc.t("Pasif:")):
			break
		if ln.strip_edges() != "":
			lines.append(ln.strip_edges())
	var passive: String = str(Items.get_def(key).get("passive", "")).strip_edges()
	if passive != "" and not lines.any(func(l: String) -> bool: return l.replace("+", "").trim_suffix(".") == passive.trim_suffix(".")):
		lines.append(Loc.t("Pasif:") + " " + passive)
	return lines


static func _item_icons(key: String) -> Array:
	var out: Array = []
	for s in (Items.get_def(key).get("stats", {}) as Dictionary):
		if Items.STAT_LABELS.has(s):
			out.append(str(ITEM_STAT_ICON.get(s, "")))
	return out
