extends RefCounted


const CYCLE_LENGTH := 600.0
const CLOCK_SPEED := 600.0 / 900.0
const PHASE_REAL_SECONDS_DAY_NIGHT := 360.0


static func clock_rate(t: float) -> float:
	t = wrap_time(t)
	if t < DAY_END:
		return DAY_END / PHASE_REAL_SECONDS_DAY_NIGHT
	if t < DUSK_END:
		return CLOCK_SPEED
	if t < NIGHT_END:
		return (NIGHT_END - DUSK_END) / PHASE_REAL_SECONDS_DAY_NIGHT
	return CLOCK_SPEED
const DAY_END := 330.0
const DUSK_END := 390.0
const NIGHT_END := 540.0
const START_TIME := 15.0
const AFTERNOON_LEAD := 50.0
const AFTERNOON_DARKNESS := 0.12
const NIGHT_VISION_MULT := 1.0

const NIGHT_LOCK_TIME := 465.0
const NIGHT_LOCK_SPEED := 70.0
const NIGHT_DEEP_MIN := 420.0
const NIGHT_DEEP_MAX := 510.0


static func night_lock_step(t: float, delta: float) -> float:
	t = wrap_time(t)
	if absf(t - NIGHT_LOCK_TIME) < 0.01:
		return NIGHT_LOCK_TIME
	var step: float = NIGHT_LOCK_SPEED * delta
	var diff: float = NIGHT_LOCK_TIME - t
	if diff > 0.0:
		return minf(t + step, NIGHT_LOCK_TIME)
	return maxf(t - step, NIGHT_LOCK_TIME)


static func is_deep_night(t: float) -> bool:
	t = wrap_time(t)
	return t >= NIGHT_DEEP_MIN and t <= NIGHT_DEEP_MAX


const TIME_KEYS: Array = [
	[0.0, Color(0.97, 0.955, 0.975), 0.98, Color(0.012, 0.008, 0.018)],
	[70.0, Color(1.0, 1.0, 1.0), 1.0, Color(0.0, 0.0, 0.0)],
	[280.0, Color(1.0, 1.0, 1.0), 1.0, Color(0.0, 0.0, 0.0)],
	[330.0, Color(1.0, 0.94, 0.86), 1.03, Color(0.015, 0.006, 0.0)],
	[360.0, Color(0.95, 0.8, 0.72), 0.95, Color(0.028, 0.01, 0.022)],
	[390.0, Color(0.45, 0.45, 0.67), 0.72, Color(0.012, 0.01, 0.04)],
	[465.0, Color(0.37, 0.41, 0.63), 0.64, Color(0.0, 0.012, 0.042)],
	[540.0, Color(0.41, 0.43, 0.65), 0.68, Color(0.01, 0.01, 0.045)],
	[570.0, Color(0.9, 0.8, 0.82), 0.92, Color(0.028, 0.012, 0.026)],
	[600.0, Color(0.97, 0.955, 0.975), 0.98, Color(0.012, 0.008, 0.018)],
]

enum Weather { CLEAR, WINDY, RAINY, STORM }
const WEATHER_NAMES := ["Açık", "Rüzgarlı", "Yağmurlu", "Sağanak"]
const WEATHER_WEIGHTS := [45.0, 20.0, 20.0, 15.0]
const WEATHER_MIN_DURATION := 90.0
const WEATHER_MAX_DURATION := 180.0
const WEATHER_FADE_TIME := 9.0
const RAIN_AMBIENT := Color(0.78, 0.82, 0.9)
const RAIN_SATURATION := 0.78
const RAIN_LIFT := Color(0.012, 0.016, 0.024)
const WIND_AMBIENT := Color(0.98, 1.0, 1.03)
const WIND_SATURATION := 0.97
const STORM_AMBIENT := Color(0.8, 0.82, 0.9)
const STORM_SATURATION := 0.85
const STORM_LIFT := Color(0.006, 0.008, 0.02)
const FLASH_AMBIENT := Color(1.3, 1.32, 1.45)
const FLASH_LIFT := Color(0.05, 0.055, 0.08)

static func weather_targets(w: int) -> Vector3:
	match w:
		Weather.WINDY:
			return Vector3(0.0, 1.0, 0.0)
		Weather.RAINY:
			return Vector3(1.0, 0.0, 0.0)
		Weather.STORM:
			return Vector3(1.0, 1.0, 1.0)
	return Vector3.ZERO

const DARKNESS_SCALE := 0.68
const LIGHT_GAIN_SCALE := 1.7
const LIGHT_STRENGTH := 0.8
const GLOW_GAIN_MAX := 0.5
const DAY_DIM_AMBIENT := Color(0.92, 0.92, 0.94)
const DAY_LIGHT_GAIN := 0.5
const DAY_GLOW_GAIN := 0.14
const DAY_ADD_GLOW := 0.35
static var DAY_DIM_STRENGTH: float = 0.0


static func apply_day_dim(g: Dictionary, strength: float) -> Dictionary:
	var light_raw: float = clampf(float(g["light_gain"]) / LIGHT_STRENGTH, 0.0, 1.0)
	var on: float = 1.0 if strength > 0.0 else 0.0
	var day_k: float = (1.0 - light_raw) * on
	var dim_k: float = day_k * clampf(strength, 0.0, 1.0)
	g["player_light_k"] = 1.0 - day_k
	g["day_glow"] = DAY_ADD_GLOW * day_k
	if day_k <= 0.0:
		return g
	var white := Color(1.0, 1.0, 1.0)
	var a: Color = (g["ambient"] as Color) * white.lerp(DAY_DIM_AMBIENT, dim_k)
	g["ambient"] = Color(a.r, a.g, a.b, 1.0)
	g["light_gain"] = maxf(float(g["light_gain"]), DAY_LIGHT_GAIN * day_k)
	g["glow_gain"] = maxf(float(g["glow_gain"]), DAY_GLOW_GAIN * day_k)
	return g


static func wrap_time(t: float) -> float:
	return fposmod(t, CYCLE_LENGTH)


static func darkness(t: float) -> float:
	t = wrap_time(t)
	if t < DAY_END - AFTERNOON_LEAD:
		return 0.0
	if t < DAY_END:
		return AFTERNOON_DARKNESS * smoothstep(DAY_END - AFTERNOON_LEAD, DAY_END, t)
	if t < DUSK_END:
		return lerpf(AFTERNOON_DARKNESS, 1.0, smoothstep(DAY_END, DUSK_END, t))
	if t < NIGHT_END:
		return 1.0
	return 1.0 - smoothstep(NIGHT_END, CYCLE_LENGTH, t)


static func vision_multiplier(t: float) -> float:
	return lerpf(1.0, NIGHT_VISION_MULT, darkness(t))


static func phase_name(t: float) -> String:
	t = wrap_time(t)
	if t < DAY_END:
		return "Gündüz"
	if t < DUSK_END:
		return "Gün batımı"
	if t < NIGHT_END:
		return "Gece"
	return "Gün doğumu"


static func pick_weather(roll: float) -> int:
	var total: float = 0.0
	for w in WEATHER_WEIGHTS:
		total += float(w)
	var acc: float = 0.0
	for i in range(WEATHER_WEIGHTS.size()):
		acc += float(WEATHER_WEIGHTS[i]) / total
		if roll < acc:
			return i
	return Weather.CLEAR


static func luminance(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


static func raw_time_grade(t: float) -> Array:
	t = wrap_time(t)
	for i in range(TIME_KEYS.size() - 1):
		var a: Array = TIME_KEYS[i]
		var b: Array = TIME_KEYS[i + 1]
		if t <= float(b[0]):
			var span: float = maxf(float(b[0]) - float(a[0]), 0.001)
			var k: float = smoothstep(0.0, 1.0, (t - float(a[0])) / span)
			return [(a[1] as Color).lerp(b[1], k), lerpf(float(a[2]), float(b[2]), k), (a[3] as Color).lerp(b[3], k)]
	var last: Array = TIME_KEYS[TIME_KEYS.size() - 1]
	return [last[1], last[2], last[3]]


static func time_grade(t: float) -> Array:
	var raw: Array = raw_time_grade(t)
	var amb: Color = raw[0]
	var white := Color(1.0, 1.0, 1.0)
	amb = white - (white - amb) * DARKNESS_SCALE
	var sat: float = float(raw[1])
	if sat < 1.0:
		sat = 1.0 - (1.0 - sat) * DARKNESS_SCALE
	return [Color(amb.r, amb.g, amb.b, 1.0), sat, raw[2]]


static func grade(t: float, rain: float, wind: float, storm: float = 0.0, flash: float = 0.0) -> Dictionary:
	var tg: Array = time_grade(t)
	var white := Color(1.0, 1.0, 1.0)
	storm = clampf(storm, 0.0, 1.0)
	flash = clampf(flash, 0.0, 1.0)
	var weather_mul: Color = white.lerp(RAIN_AMBIENT, clampf(rain, 0.0, 1.0)) * white.lerp(WIND_AMBIENT, clampf(wind, 0.0, 1.0)) 			* white.lerp(STORM_AMBIENT, storm)
	var ambient: Color = (tg[0] as Color) * weather_mul
	var saturation: float = float(tg[1]) * lerpf(1.0, RAIN_SATURATION, clampf(rain, 0.0, 1.0)) * lerpf(1.0, WIND_SATURATION, clampf(wind, 0.0, 1.0)) 			* lerpf(1.0, STORM_SATURATION, storm)
	var lift: Color = (tg[2] as Color) + RAIN_LIFT * clampf(rain, 0.0, 1.0) + STORM_LIFT * storm
	if flash > 0.0:
		ambient = ambient.lerp(FLASH_AMBIENT, flash)
		lift = lift + FLASH_LIFT * flash
		saturation = lerpf(saturation, 0.8, flash)
	var raw_ambient: Color = (raw_time_grade(t)[0] as Color) * weather_mul
	var light_raw: float = clampf((1.0 - luminance(raw_ambient)) * LIGHT_GAIN_SCALE, 0.0, 1.0)
	return {
		"ambient": Color(ambient.r, ambient.g, ambient.b, 1.0),
		"saturation": saturation,
		"lift": Color(lift.r, lift.g, lift.b, 1.0),
		"light_gain": light_raw * LIGHT_STRENGTH,
		"glow_gain": GLOW_GAIN_MAX * light_raw * LIGHT_STRENGTH,
	}


const TONE_RAIN_LOSS := 0.6
const TONE_SAND_LOSS := 0.5
const TONE_SHADOW_AMOUNT := 0.42
const TONE_LIGHT_AMOUNT := 0.6
const TONE_LOW_BASE := 0.8
const TONE_LOW_TINT := 0.1
const TONE_HIGH_BASE := 0.94
const TONE_HIGH_TINT := 0.22
const TONE_SUN_ADD := 0.05


static func tone_strength(t: float, rain: float, sand: float) -> float:
	return (1.0 - darkness(t)) * (1.0 - TONE_RAIN_LOSS * clampf(rain, 0.0, 1.0)) * (1.0 - TONE_SAND_LOSS * clampf(sand, 0.0, 1.0))


static func tone_uniforms(shadow: Color, light: Color) -> Dictionary:
	var s := Vector3(shadow.r, shadow.g, shadow.b)
	var l := Vector3(light.r, light.g, light.b)
	var s_max: float = maxf(s.x, maxf(s.y, s.z))
	var l_max: float = maxf(l.x, maxf(l.y, l.z))
	return {
		"tone_shadow": Vector3.ONE + (s / luminance(shadow) - Vector3.ONE) * TONE_SHADOW_AMOUNT,
		"tone_light": Vector3.ONE + (l / luminance(light) - Vector3.ONE) * TONE_LIGHT_AMOUNT,
		"tone_low": Vector3.ONE * TONE_LOW_BASE + s / s_max * TONE_LOW_TINT,
		"tone_high": Vector3.ONE * TONE_HIGH_BASE + l / l_max * TONE_HIGH_TINT,
		"tone_sun": l * TONE_SUN_ADD,
	}


static func is_identity(g: Dictionary) -> bool:
	var a: Color = g["ambient"]
	var l: Color = g["lift"]
	return a.r > 0.997 and a.g > 0.997 and a.b > 0.997 and a.r < 1.003 and a.g < 1.003 and a.b < 1.003 \
			and absf(float(g["saturation"]) - 1.0) < 0.003 and l.r + l.g + l.b < 0.003
