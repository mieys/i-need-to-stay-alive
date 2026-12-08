extends RefCounted


const BASE_TIER := 10
const BOSS_EVERY_LAYERS := 3
const FIRST_WAVE_SIZE := 3
const WAVE_SIZE_STEP := 2
const MAX_WAVE_SIZE := 13
const BOSS_TRIGGER_FRACTION := 0.75

const HEALTH_COMPOUND_PER_LAYER := 0.08
const DAMAGE_COMPOUND_PER_LAYER := 0.05
const CAP_PER_LAYER := 3
const CAP_MAX_EXTRA := 60
const WAVE_POOL := ["minotaur1", "underground1", "balkabagi1", "wendigo1", "banshee1", "ucansetan1"]
const POOL_FIRST_WAVE_SIZE := 2
const POOL_WAVE_SIZE_STEP := 1
const BOSS_HEALTH_PER_WAVE := 0.5
const BOSS_DAMAGE_PER_WAVE := 0.25


static func layer_for_elapsed(elapsed: float, layer_seconds: float) -> int:
	if layer_seconds <= 0.0:
		return 1
	return 1 + int(maxf(elapsed, 0.0) / layer_seconds)


static func scale_tier(layer: int) -> int:
	return BASE_TIER + maxi(layer, 1)


static func is_boss_wave_layer(layer: int) -> bool:
	return layer >= BOSS_EVERY_LAYERS and layer % BOSS_EVERY_LAYERS == 0


@warning_ignore("integer_division")
static func wave_number(layer: int) -> int:
	return layer / BOSS_EVERY_LAYERS if is_boss_wave_layer(layer) else 0


static func boss_wave_size(layer: int) -> int:
	var n: int = wave_number(layer)
	if n <= 0:
		return 0
	return clampi(FIRST_WAVE_SIZE + (n - 1) * WAVE_SIZE_STEP, FIRST_WAVE_SIZE, MAX_WAVE_SIZE)


static func pool_wave_size(layer: int) -> int:
	var n: int = wave_number(layer)
	if n <= 0:
		return 0
	return clampi(POOL_FIRST_WAVE_SIZE + (n - 1) * POOL_WAVE_SIZE_STEP, POOL_FIRST_WAVE_SIZE, WAVE_POOL.size())


static func layer_for_scale_tier(scale_tier: int) -> int:
	return maxi(scale_tier - BASE_TIER, 0)


static func creature_health_mult(scale_tier: int) -> float:
	var layer: int = layer_for_scale_tier(scale_tier)
	return 1.0 if layer <= 1 else pow(1.0 + HEALTH_COMPOUND_PER_LAYER, float(layer - 1))


static func creature_damage_mult(scale_tier: int) -> float:
	var layer: int = layer_for_scale_tier(scale_tier)
	return 1.0 if layer <= 1 else pow(1.0 + DAMAGE_COMPOUND_PER_LAYER, float(layer - 1))


static func extra_enemy_cap(layer: int) -> int:
	return 0 if layer <= 1 else mini((layer - 1) * CAP_PER_LAYER, CAP_MAX_EXTRA)


static func boss_health_mult(scale_tier: int) -> float:
	var n: int = wave_number(layer_for_scale_tier(scale_tier))
	return 1.0 + BOSS_HEALTH_PER_WAVE * float(maxi(n - 1, 0))


static func boss_damage_mult(scale_tier: int) -> float:
	var n: int = wave_number(layer_for_scale_tier(scale_tier))
	return 1.0 + BOSS_DAMAGE_PER_WAVE * float(maxi(n - 1, 0))


static func layer_start_elapsed(layer: int, layer_seconds: float) -> float:
	return float(maxi(layer, 1) - 1) * layer_seconds


static func boss_trigger_elapsed(layer: int, layer_seconds: float) -> float:
	return (float(maxi(layer, 1) - 1) + BOSS_TRIGGER_FRACTION) * layer_seconds


static func pick_wave_ids(pool: Array, count: int, rng: RandomNumberGenerator = null) -> Array:
	var bag: Array = pool.duplicate()
	var out: Array = []
	var take: int = mini(maxi(count, 0), bag.size())
	for i in range(take):
		var j: int = (rng.randi_range(i, bag.size() - 1) if rng != null else randi_range(i, bag.size() - 1))
		var tmp = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
		out.append(bag[i])
	return out
