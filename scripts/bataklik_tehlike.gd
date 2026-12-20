extends RefCounted


const SINK_DELAY := 1.5
const PULL_TIME := 0.6
const SINK_SHOW_FROM := 0.5
const SINK_EXTRA_PX := 4
const MOVE_INPUT_MIN := 0.2
const STILL_EPS_PX := 0.5
const JUMP_FREE_PX := 12.0

const WET_TIME := 14.0
const DRY_TIME := 25.0
const WET_RAIN_FROM := 0.4
const WET_EDGE_DRY := 1.05
const WET_EDGE_FULL := 0.15
const HEAVY_RAIN_SHARE := 0.4

const PUSU_WADE_MIN := 3.0
const PUSU_CHECK := 0.25
const PUSU_CHANCE := 0.12
const PUSU_COOLDOWN := 35.0
const PUSU_PACK_MIN := 2
const PUSU_PACK_MAX := 3
const PUSU_DIST_MIN := 56.0
const PUSU_DIST_MAX := 110.0
const PUSU_ATTEMPTS := 10
const PUSU_WARN := 0.8
const PUSU_EXCLUDED := {"hayalet": true, "yarasa": true, "ucansetan": true, "banshee": true, "rontgen": true, "underground": true,
	"sandworm": true, "kabak": true}

const MapProfilesScript := preload("res://scripts/map_profiles.gd")


static func enabled() -> bool:
	return MapProfilesScript.swamp_hazards()


static func sink_step(still: float, pull: float, delta: float, wants_move: bool, moved_px: float) -> Vector2:
	if moved_px > JUMP_FREE_PX:
		return Vector2.ZERO
	if pull > 0.0:
		pull -= delta
		if pull <= 0.0:
			return Vector2.ZERO
		return Vector2(still, pull)
	if is_sunk(still):
		if wants_move:
			return Vector2(still, PULL_TIME)
		return Vector2(still, 0.0)
	if wants_move or moved_px > STILL_EPS_PX:
		return Vector2.ZERO
	return Vector2(minf(still + delta, SINK_DELAY), 0.0)


static func wet_step(wet: float, rain: float, delta: float) -> float:
	if rain >= WET_RAIN_FROM:
		return minf(1.0, wet + delta / WET_TIME)
	return maxf(0.0, wet - delta / DRY_TIME)


static func wet_edge(wet: float) -> float:
	return lerpf(WET_EDGE_DRY, WET_EDGE_FULL, clampf(wet, 0.0, 1.0))


static func is_sunk(still: float) -> bool:
	return still >= SINK_DELAY


static func sink_mult(pull: float) -> float:
	return 0.0 if pull > 0.0 else 1.0


static func sink_px(still: float, pull: float) -> int:
	var k: float
	if pull > 0.0:
		k = pull / PULL_TIME
	else:
		k = clampf((still - SINK_SHOW_FROM) / (SINK_DELAY - SINK_SHOW_FROM), 0.0, 1.0)
	return int(round(k * SINK_EXTRA_PX))


static func status_entry(still: float, pull: float) -> Dictionary:
	if pull > 0.0 or is_sunk(still):
		return {"id": "wade_sink", "kind": "sink", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0}
	return {}


static func pusu_ready(wade_time: float, cooldown_left: float) -> bool:
	return wade_time >= PUSU_WADE_MIN and cooldown_left <= 0.0


static func pusu_id_ok(id: String) -> bool:
	var fam: String = id
	while fam.length() > 0 and fam[fam.length() - 1] >= "0" and fam[fam.length() - 1] <= "9":
		fam = fam.left(fam.length() - 1)
	return not PUSU_EXCLUDED.has(fam)
