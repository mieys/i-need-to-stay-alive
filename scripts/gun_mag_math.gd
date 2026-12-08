extends RefCounted

const MAGS := {
	"tabanca": {"size": 6, "burst": 0.8, "pitch": 1.0, "port": Vector2(-6, -6), "casing_row": 0},
	"tufek": {"size": 5, "burst": 0.8, "pitch": 0.86, "port": Vector2(-7, -5), "casing_row": 1},
	"pompali": {"size": 7, "burst": 0.8, "pitch": 0.78, "port": Vector2(-5, -4), "casing_row": 4},
	"makineli": {"size": 30, "burst": 1.0, "pitch": 1.08, "port": Vector2(4, -10), "casing_row": 0,
		"ramp": {"start": 1.6, "mult": 0.92, "floor": 0.27}},
}

const RAMP_MIN_GAP := 0.05
const RAMP_MIN_RELOAD := 0.4


static func has_ramp(key: String) -> bool:
	return MAGS.get(key, {}).has("ramp")


static func ramp_factor(key: String, k: int, floor_mult: float = 1.0) -> float:
	var r: Dictionary = MAGS.get(key, {}).get("ramp", {})
	if r.is_empty():
		return float(MAGS.get(key, {}).get("burst", 1.0))
	return maxf(float(r["floor"]) * floor_mult, float(r["start"]) * pow(float(r["mult"]), float(maxi(0, k))))


static func ramp_gap(key: String, avg_wait: float, k: int, floor_mult: float = 1.0) -> float:
	return maxf(RAMP_MIN_GAP, ramp_factor(key, k, floor_mult) * avg_wait)


static func ramp_at_top(key: String, k: int, floor_mult: float = 1.0) -> bool:
	var r: Dictionary = MAGS.get(key, {}).get("ramp", {})
	if r.is_empty():
		return false
	return float(r["start"]) * pow(float(r["mult"]), float(maxi(0, k))) <= float(r["floor"]) * floor_mult + 0.0001


static func ramp_heat(key: String, k: int, floor_mult: float = 1.0) -> float:
	var r: Dictionary = MAGS.get(key, {}).get("ramp", {})
	if r.is_empty():
		return 0.0
	var s: float = float(r["start"])
	var fl: float = float(r["floor"]) * floor_mult
	return clampf((s - ramp_factor(key, k, floor_mult)) / maxf(0.0001, s - fl), 0.0, 1.0)

const IDLE_RELOAD_DELAY := 1.2


static func has_mag(key: String) -> bool:
	return MAGS.has(key)


static func mag_size(key: String) -> int:
	return int(MAGS.get(key, {}).get("size", 0))


static func cfg(key: String) -> Dictionary:
	return MAGS.get(key, {})


static func burst_wait(key: String, avg_wait: float) -> float:
	return avg_wait * float(MAGS.get(key, {}).get("burst", 1.0))


static func reload_time(key: String, avg_wait: float) -> float:
	var n: int = mag_size(key)
	if n <= 0:
		return 0.0
	if has_ramp(key):
		var fired: float = 0.0
		for k in n - 1:
			fired += ramp_gap(key, avg_wait, k)
		return maxf(RAMP_MIN_RELOAD, float(n) * avg_wait - fired)
	var b: float = float(MAGS[key].get("burst", 1.0))
	return maxf(0.0, (float(n) - float(n - 1) * b) * avg_wait)


static func cycle_time(key: String, avg_wait: float) -> float:
	if has_ramp(key):
		var fired: float = 0.0
		for k in mag_size(key) - 1:
			fired += ramp_gap(key, avg_wait, k)
		return fired + reload_time(key, avg_wait)
	return float(mag_size(key) - 1) * burst_wait(key, avg_wait) + reload_time(key, avg_wait)
