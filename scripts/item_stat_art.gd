extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const HT := preload("res://scripts/hud_theme.gd")
const DIR := "res://assets/ui/stat_icons/"
const ICONS := {
	"damage_bonus": DIR + "damage.png", "item_fire_rate_percent": DIR + "fire_rate.png",
	"crit_chance_bonus": DIR + "crit_chance.png", "item_crit_damage_bonus": DIR + "crit_damage.png", "max_health": DIR + "max_health.png",
	"item_health_regen": DIR + "health_regen.png", "lifesteal_percent": DIR + "lifesteal.png",
	"item_shield_power_flat": DIR + "shield_amount.png", "item_shield_regen_flat": DIR + "shield_regen.png",
	"item_shield_regen_percent": DIR + "shield_regen.png", "shield_pen_percent": DIR + "shield_pen_percent.png",
	"cooldown_reduction_percent": DIR + "cooldown_reduction.png", "item_speed_percent": DIR + "speed.png",
	"dodge_chance": DIR + "dodge.png", "heal_shield_power": DIR + "heal_power.png",
	"luck": DIR + "luck.png", "exp_gain_percent": DIR + "exp_gain.png",
	"shield_protection_bonus": DIR + "shield_protection.png",
}
const INK_KEY := {
	"damage_bonus": "damage", "item_fire_rate_percent": "attack_speed", "crit_chance_bonus": "crit", "item_crit_damage_bonus": "crit",
	"max_health": "health", "item_health_regen": "health", "lifesteal_percent": "health",
	"item_shield_power_flat": "shield", "item_shield_regen_flat": "shield", "item_shield_regen_percent": "shield",
	"shield_protection_bonus": "shield", "shield_pen_percent": "shield_pen", "cooldown_reduction_percent": "cooldown",
	"item_speed_percent": "speed", "dodge_chance": "speed", "heal_shield_power": "health", "luck": "luck", "exp_gain_percent": "exp",
}


static func ink(stat: String) -> Color:
	return Color(HT.INK[INK_KEY.get(stat, "text")])


static func rows(item_key: String) -> Array:
	var out: Array = []
	var stats: Dictionary = Items.get_def(item_key).get("stats", {})
	for s: String in stats:
		if not Items.STAT_LABELS.has(s):
			continue
		var percent: bool = bool(Items.STAT_LABELS[s][1])
		var num: String = Items._num(float(stats[s]) * (100.0 if percent else 1.0))
		out.append({
			"icon": str(ICONS.get(s, "")), "ink": ink(s), "label": Loc.t(Items.STAT_LABELS[s][0]),
			"value": Loc.pct("+%" + num) if percent else "+" + num,
		})
	return out
