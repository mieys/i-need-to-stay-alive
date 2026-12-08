extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const GAIN_STEP := 0.3
const COST_STEP := 0.15
const MIN_MAX_HEALTH := 40.0
const MIN_SPEED_CARD := -0.30
const MIN_SHIELD_PERCENT := -0.5
const MAX_INTERVAL_MULT := 3.0
const CAT_TRADE := "Takas"

const STATS := {
	"damage": {"label": "Saldırı Gücü", "step": 1.0, "pct": false},
	"max_health": {"label": "Azami Can", "step": 1.0, "pct": false},
	"speed": {"label": "Hareket Hızı", "step": 0.005, "pct": true},
	"fire_rate": {"label": "Saldırı Hızı", "step": 0.005, "pct": true},
	"lifesteal": {"label": "Can Çalma", "step": 0.005, "pct": true},
	"shield": {"label": "Mana Kalkanı", "step": 0.005, "pct": true},
	"crit_chance": {"label": "Kritik Oran", "step": 0.005, "pct": true},
	"crit_damage": {"label": "Kritik Hasar", "step": 0.005, "pct": true},
	"dodge": {"label": "Sıvışma", "step": 0.005, "pct": true},
}

const GAIN_CAP_KEY := {"crit_chance": "crit_chance_bonus", "dodge": "dodge_chance"}

const DEFS := {
	"trade_glass": {"title": "Cam Top", "kind": "trade", "icon": "damage", "gain": ["damage", 8.0], "cost": ["max_health", 15.0]},
	"trade_bulwark": {"title": "Demir Kabuk", "kind": "trade", "icon": "max_health", "gain": ["max_health", 30.0], "table_k": 1.5, "cost": ["fire_rate", 0.06]},
	"trade_boots": {"title": "Rüzgâr Ayakları", "kind": "trade", "icon": "speed", "gain": ["speed", 0.07], "cost": ["max_health", 11.0]},
	"trade_trigger": {"title": "Çılgın Tetik", "kind": "trade", "icon": "fire_rate", "gain": ["fire_rate", 0.07], "cost": ["shield", 0.06]},
	"trade_blood": {"title": "Kan Anlaşması", "kind": "trade", "icon": "lifesteal", "gain": ["lifesteal", 0.03], "table_k": 1.5, "cost": ["speed", 0.04]},
	"trade_aegis": {"title": "Dev Kalkan", "kind": "trade", "icon": "shield_amount", "gain": ["shield", 0.09], "cost": ["speed", 0.06]},
	"trade_adrenaline": {"title": "Adrenalin", "kind": "trade", "icon": "fire_rate", "gain": ["fire_rate", 0.07], "cost": ["max_health", 15.0]},
	"trade_sight": {"title": "Sabit Nişan", "kind": "trade", "icon": "crit_chance", "gain": ["crit_chance", 0.06], "cost": ["speed", 0.04]},
	"trade_executioner": {"title": "Cellat", "kind": "trade", "icon": "crit_damage", "gain": ["crit_damage", 0.10], "cost": ["shield", 0.06]},
	"trade_cloak": {"title": "Hayalet Pelerin", "kind": "trade", "icon": "dodge", "gain": ["dodge", 0.05], "cost": ["max_health", 11.0]},
	"trade_light": {"title": "Hafif Kuşanım", "kind": "trade", "icon": "speed", "gain": ["speed", 0.07], "cost": ["shield", 0.08]},
}
const ORDER := ["trade_glass", "trade_bulwark", "trade_boots", "trade_trigger", "trade_blood", "trade_aegis",
	"trade_adrenaline", "trade_sight", "trade_executioner", "trade_cloak", "trade_light"]

const PLAIN_COSTS := {}


static func is_special(id: String) -> bool:
	return DEFS.has(id)


static func is_trade(id: String) -> bool:
	return str((DEFS.get(id, {}) as Dictionary).get("kind", "")) == "trade"


static func is_plain(id: String) -> bool:
	return PLAIN_COSTS.has(id)


static func has_cost(id: String) -> bool:
	return cost_stat(id) != ""


static func _cost_entry(id: String) -> Array:
	if DEFS.has(id):
		return (DEFS[id] as Dictionary).get("cost", [])
	return PLAIN_COSTS.get(id, [])


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func stat_label(stat: String) -> String:
	return Loc.t(str((STATS.get(stat, {}) as Dictionary).get("label", stat)))


static func _round_to(stat: String, value: float) -> float:
	return snappedf(value, float((STATS.get(stat, {}) as Dictionary).get("step", 0.005)))


static func gain_value(id: String, tier: int) -> float:
	var d: Dictionary = DEFS.get(id, {})
	var g: Array = d.get("gain", [])
	if g.size() < 2:
		return 0.0
	var k: float = float(d.get("table_k", 0.0))
	if k > 0.0:
		var table_base: float = TierSystem.health_card_for_tier(tier) if str(g[0]) == "max_health" else TierSystem.lifesteal_percent_for_tier(tier)
		return _round_to(str(g[0]), table_base * k)
	return _round_to(str(g[0]), float(g[1]) * (1.0 + float(maxi(tier, 1) - 1) * GAIN_STEP))


static func cost_value(id: String, tier: int) -> float:
	var c: Array = _cost_entry(id)
	if c.size() < 2:
		return 0.0
	return _round_to(str(c[0]), float(c[1]) * (1.0 + float(maxi(tier, 1) - 1) * COST_STEP))


static func gain_stat(id: String) -> String:
	var g: Array = (DEFS.get(id, {}) as Dictionary).get("gain", [])
	if g.size() >= 2:
		return str(g[0])
	return plain_gain_stat(id)


static func plain_gain_stat(id: String) -> String:
	match id:
		"speed", "max_health", "damage", "fire_rate", "lifesteal":
			return id
		"shield_amount":
			return "shield"
	return ""


static func cost_stat(id: String) -> String:
	var c: Array = _cost_entry(id)
	return str(c[0]) if c.size() >= 2 else ""


static func format_amount(stat: String, value: float) -> String:
	if bool((STATS.get(stat, {}) as Dictionary).get("pct", false)):
		var p: float = value * 100.0
		return Loc.t("%%%s") % (str(int(round(p))) if is_equal_approx(p, round(p)) else "%.1f" % p)
	return str(int(round(value)))


static func gain_text(id: String, tier: int) -> String:
	return "+" + format_amount(gain_stat(id), gain_value(id, tier))


static func cost_text(id: String, tier: int) -> String:
	var s: String = cost_stat(id)
	if s == "":
		return ""
	return "-%s %s" % [format_amount(s, cost_value(id, tier)), stat_label(s)]


static func verb_text(id: String, tier: int) -> String:
	return cost_text(id, tier)


static func as_card(id: String) -> Dictionary:
	var d: Dictionary = def(id)
	if d.is_empty():
		return {}
	return {"id": id, "title": str(d["title"]), "desc": "", "cat": CAT_TRADE,
		"icon": str(d["icon"]), "special": true, "kind": str(d["kind"]),
		"gain_label": stat_label(gain_stat(id))}


static func can_pay(id: String, player: Node) -> bool:
	if not has_cost(id):
		return true
	if player == null or not is_instance_valid(player):
		return true
	var stat: String = cost_stat(id)
	var amount: float = cost_value(id, 1)
	match stat:
		"max_health":
			return _num(player, "max_health", 100.0) - amount >= MIN_MAX_HEALTH
		"speed":
			return _num(player, "speed_card_percent", 0.0) - amount >= MIN_SPEED_CARD
		"shield":
			return _num(player, "shield_max_percent", 0.0) - amount >= MIN_SHIELD_PERCENT
		"fire_rate":
			return _num(player, "fire_rate_mult", 1.0) / maxf(0.2, 1.0 - amount) <= MAX_INTERVAL_MULT
	return true


static func _num(player: Node, prop: String, fallback: float) -> float:
	var v: Variant = player.get(prop)
	return float(v) if v != null else fallback


static func available_ids(player: Node) -> Array:
	var out: Array = []
	for id: String in ORDER:
		if not can_pay(id, player):
			continue
		if gain_is_capped(id, player):
			continue
		out.append(id)
	return out


static func gain_is_capped(id: String, player: Node) -> bool:
	if player == null or not is_instance_valid(player) or not player.has_method("is_stat_capped"):
		return false
	var key: String = str(GAIN_CAP_KEY.get(gain_stat(id), ""))
	return key != "" and bool(player.call("is_stat_capped", key))


static func auto_value(_id: String) -> float:
	return 0.7
