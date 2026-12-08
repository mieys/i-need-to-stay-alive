class_name TierSystem

const NAMES := ["Sıradan", "Nadir", "Epik", "Efsanevi"]
const COLORS := [
	Color("#5a3a20"),
	Color("#2c56b0"),
	Color("#7430ac"),
	Color("#b0281e"),
]
const WEIGHTS := [50.0, 32.0, 14.0, 4.0]

const TIER_LUCK_WEIGHT_BONUS_PER_POINT := 0.04
const TIER_LUCK_CAP := 20.0
const LUCK_CARD_BASE := 3.0


static func luck_card_for_tier(tier: int) -> float:
	return LUCK_CARD_BASE * (1.0 + float(maxi(tier, 1) - 1) * 0.3)

const LIFESTEAL_CARD_BY_TIER := [0.02, 0.04, 0.06, 0.08]

static func lifesteal_percent_for_tier(tier: int) -> float:
	return LIFESTEAL_CARD_BY_TIER[clampi(tier, 1, LIFESTEAL_CARD_BY_TIER.size()) - 1]

const HEALTH_CARD_BY_TIER := [20.0, 35.0, 50.0, 70.0]

static func health_card_for_tier(tier: int) -> float:
	return HEALTH_CARD_BY_TIER[clampi(tier, 1, HEALTH_CARD_BY_TIER.size()) - 1]


const REGEN_CARD_BY_TIER := [2.0, 4.0, 6.0, 8.0]


static func regen_card_for_tier(tier: int) -> float:
	return REGEN_CARD_BY_TIER[clampi(tier, 1, REGEN_CARD_BY_TIER.size()) - 1]


const SHIELD_REGEN_CARD_BY_TIER := [0.8, 1.2, 1.6, 2.0]


static func shield_regen_card_for_tier(tier: int) -> float:
	return SHIELD_REGEN_CARD_BY_TIER[clampi(tier, 1, SHIELD_REGEN_CARD_BY_TIER.size()) - 1]


const HEAL_POWER_CARD_BY_TIER := [0.02, 0.03, 0.04, 0.05]


static func heal_power_card_for_tier(tier: int) -> float:
	return HEAL_POWER_CARD_BY_TIER[clampi(tier, 1, HEAL_POWER_CARD_BY_TIER.size()) - 1]

const FRAME_TEXTURES := [
	preload("res://assets/ui/game/tier_card_1.png"),
	preload("res://assets/ui/game/tier_card_2.png"),
	preload("res://assets/ui/game/tier_card_3.png"),
	preload("res://assets/ui/game/tier_card_4.png"),
]

const MINI_FRAME_TEXTURES := [
	preload("res://assets/ui/game/tier_slot_1.png"),
	preload("res://assets/ui/game/tier_slot_2.png"),
	preload("res://assets/ui/game/tier_slot_3.png"),
	preload("res://assets/ui/game/tier_slot_4.png"),
]

static func roll(luck: float = 0.0) -> int:
	var effective_weights: Array = WEIGHTS.duplicate()
	if luck > 0.0:
		var mult: float = 1.0 + minf(luck, TIER_LUCK_CAP) * TIER_LUCK_WEIGHT_BONUS_PER_POINT
		for i in range(1, effective_weights.size()):
			effective_weights[i] *= pow(mult, float(i))
	var total: float = 0.0
	for w in effective_weights:
		total += w
	var r: float = randf() * total
	var acc: float = 0.0
	for i in range(effective_weights.size()):
		acc += effective_weights[i]
		if r <= acc:
			return i + 1
	return 1
