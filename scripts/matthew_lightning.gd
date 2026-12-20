extends RefCounted


const CHAR_ID := 3
const Q_SKILL_ID := 43
const E_SKILL_ID := 50
const R_SKILL_ID := 9

const TEXEL := 1.212
const WORLD_TEXEL := 0.795
const BODY_CENTER := Vector2(0.0, -3.0)
const HEAD_TOP := Vector2(0.0, -28.0)

const MOMENTUM_MAX := 0.15
const MOVE_TO_ATTACK_RATIO := 0.5
const MOMENTUM_GAIN_PER_SEC := 0.01
const MOMENTUM_DECAY_TIME := 5.0
const MOVING_SPEED := 20.0
const GHOST_MAX := 7
const GHOST_GAP := 0.06
const GHOST_HISTORY_SEC := 0.52
const GHOST_SLOW_IN_TIME := 0.6
const GHOST_BASE_SPEED := 81.9
const GHOST_STEP := 0.1
const GHOST_FRONT_ALPHA := 0.6
const GHOST_TELEPORT_DIST := 120.0
const LINE_LIFE := 0.35
const LINE_LEN_K := 0.3
const LINE_MAX_PX := 70.0
const LINE_RATE_BASE := 2.0
const LINE_RATE_PER_GHOST := 2.0
const LINE_CRACK_SEC := 0.1
const LINE_ALPHA := 0.85
const BALL_LINE_MIN_GHOSTS := 2
const TRAIL_HIT_RADIUS := 6.0
const TRAIL_HIT_INTERVAL := 3.0
const TRAIL_STUN := 1.0
const TRAIL_DAMAGE_RATIO := 0.8
const TRAIL_SCAN_INTERVAL := 0.1

const Q_DASH_SPEED := 1400.0
const Q_DASH_MIN_TIME := 0.05
const Q_DASH_MAX_TIME := 0.16
const Q_STRIKE_TIME := 0.14
const Q_STRIKE_ANIM_SPEED := 1.0
const Q_STOP_GAP := 4.0
const Q_WALL_CLEARANCE := 10.0
const Q_GLOW_LEVEL := 0.9
const Q_GLOW_FADE_MSEC := 300
const BOLT_STAGE_TIME := 0.05
const BOLT_TILE_LEN := 40
const BOLT_TILE_PAD := 3
const BOLT_TILE_W := BOLT_TILE_LEN + BOLT_TILE_PAD
const BOLT_TILE_H := 49
const BOLT_TILE_CY := 24
const BOLT_STAGES := 6
const BOLT_ROW_START := 0
const BOLT_START_VARIANTS := 2
const BOLT_ROW_MID := 2
const BOLT_MID_VARIANTS := 5
const BOLT_ROW_END := 7
const BOLT_END_VARIANTS := 2
const BOLT_FORK_VARIANTS: Array[int] = [0, 3]

const BALL_DURATION := 3.0
const BALL_COOLDOWN := 20.0
const BALL_SPEED_BONUS := 0.2
const BALL_DAMAGE_REDUCTION := 0.8
const BALL_HIT_SPEED_PER := 0.05
const BALL_HIT_SPEED_TIME := 1.0
const BALL_HIT_SPEED_MAX_STACKS := 5
const EVO_BALL_HIT_SPEED_MAX_STACKS := 8
const BALL_DAMAGE_RATIO := 2.0
const BALL_REHIT_INTERVAL := 0.5
const BALL_REACH := 10.5
const BALL_BIG_MULT := 1.5
const BALL_FLING_DISTANCE := 140.0
const BALL_CHAIN_PUSH := 70.0
const BALL_CHAIN_CORRIDOR := 6.0
const EVO_BALL_EXTRA_DURATION := 1.5
const EVO_BALL_HEAL_RATIO := 0.05
const EVO_BALL_SPEED_PER_PERCENT := 10.0

const GLOW_START := 0.02
const BURST_AP_RATIO := 4.0
const BURST_RADIUS := 220.0
const BURST_KNOCKBACK := 260.0
const BURST_MAX_BOLTS := 6
const BURST_GLOW_TIME := 0.8
const BURST_STUN_TIME := 1.0
const BURST_STUN_DELAY := 0.2
const SELF_DAZE_TIME := 1.0
const DAZE_STARS_POS := Vector2(0.0, -84.0)
const DAZE_STARS_SCALE := Vector2(2.0, 2.0)
const DAZE_ANIM_SPEED := 0.6
const GLOW_SHADER_PATH := "res://shaders/matthew_glow.gdshader"
const ULT_SPEED_MULT := 1.2
const ULT_SPEED_RAMP_PER_SEC := 0.05
const CHARGE_AP_PER_BASE_SEC := 0.15
const ULT_VISUAL_FULL_BONUS := 3.0
const EVO_CHARGE_SPEED_MULT := 1.5

const SHEET_DIR := "res://assets/fx/matthew_lightning/"
const SHEETS := {
	"impact": {"fw": 56, "fh": 56, "n": 5, "fps": 16.0},
	"impact_ring": {"fw": 72, "fh": 72, "n": 5, "fps": 16.0},
	"ball": {"fw": 60, "fh": 60, "n": 8, "fps": 12.0, "loop": true},
	"ball_big": {"fw": 80, "fh": 80, "n": 8, "fps": 12.0, "loop": true},
	"form_burst": {"fw": 74, "fh": 74, "n": 4, "fps": 16.0},
	"shield_loop": {"fw": 96, "fh": 96, "n": 24, "cols": 6, "fps": 12.0, "loop": true},
	"shield_pop": {"fw": 196, "fh": 196, "n": 8, "fps": 14.0},
	"nova": {"fw": 440, "fh": 440, "n": 14, "cols": 5, "fps": 18.0},
	"cast": {"fw": 64, "fh": 110, "n": 5, "fps": 14.0},
}
const CAST_TARGET_FROM_CENTER := Vector2(0.0, 31.0)

static var _frames_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

const FxPixelGlowScript := preload("res://scripts/fx_pixel_glow.gd")
const FX_GLOW: float = FxPixelGlowScript.GLOW
const FX_GLOW_SHADER: Shader = FxPixelGlowScript.SHADER


static func glow_material(cell_px: Vector2) -> ShaderMaterial:
	return FxPixelGlowScript.material(cell_px)


static func sheet_texture(kind: String) -> Texture2D:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var path: String = SHEET_DIR + kind + ".png"
	var tex: Texture2D = (load(path) as Texture2D) if ResourceLoader.exists(path) else null
	_tex_cache[kind] = tex
	return tex


static func frames(kind: String) -> SpriteFrames:
	if _frames_cache.has(kind):
		return _frames_cache[kind]
	var cfg: Dictionary = SHEETS.get(kind, {})
	var tex: Texture2D = sheet_texture(kind) if not cfg.is_empty() else null
	if tex == null:
		return null
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	sf.add_animation(&"fx")
	sf.set_animation_loop(&"fx", bool(cfg.get("loop", false)))
	sf.set_animation_speed(&"fx", float(cfg["fps"]))
	var n: int = int(cfg["n"])
	var cols: int = int(cfg.get("cols", n))
	var fw: float = float(cfg["fw"])
	var fh: float = float(cfg["fh"])
	for i in range(n):
		var at := AtlasTexture.new()
		at.atlas = tex
		@warning_ignore("integer_division")
		at.region = Rect2(float(i % cols) * fw, float(i / cols) * fh, fw, fh)
		sf.add_frame(&"fx", at)
	_frames_cache[kind] = sf
	return sf


static func make_sprite(kind: String, px: float = TEXEL) -> AnimatedSprite2D:
	var sf: SpriteFrames = frames(kind)
	if sf == null:
		return null
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.sprite_frames = sf
	spr.centered = true
	spr.scale = Vector2.ONE * px
	spr.animation = &"fx"
	var cfg: Dictionary = SHEETS[kind]
	spr.material = glow_material(Vector2(float(cfg["fw"]), float(cfg["fh"])))
	return spr


static func step_momentum(momentum: float, moving: bool, delta: float) -> float:
	if moving:
		return minf(MOMENTUM_MAX, momentum + MOMENTUM_GAIN_PER_SEC * delta)
	return maxf(0.0, momentum - (MOMENTUM_MAX / MOMENTUM_DECAY_TIME) * delta)


static func is_empowered(momentum: float) -> bool:
	return momentum >= MOMENTUM_MAX - 0.0005


static func trail_level(momentum: float, moving: bool) -> int:
	if not moving:
		return 0
	return 2 if is_empowered(momentum) else 1


static func fire_interval_mult(move_speed_percent: int) -> float:
	return 1.0 / (1.0 + float(maxi(move_speed_percent, 0)) * MOVE_TO_ATTACK_RATIO / 100.0)


static func step_ball_speed_stacks(stacks: Array, delta: float) -> void:
	for i in range(stacks.size() - 1, -1, -1):
		stacks[i] = float(stacks[i]) - delta
		if float(stacks[i]) <= 0.0:
			stacks.remove_at(i)


static func add_ball_speed_stack(stacks: Array, max_stacks: int) -> void:
	if stacks.size() >= max_stacks and not stacks.is_empty():
		var oldest: int = 0
		for i in range(1, stacks.size()):
			if float(stacks[i]) < float(stacks[oldest]):
				oldest = i
		stacks[oldest] = BALL_HIT_SPEED_TIME
		return
	stacks.append(BALL_HIT_SPEED_TIME)


static func ball_speed_mult(stack_count: int) -> float:
	return 1.0 + BALL_SPEED_BONUS + BALL_HIT_SPEED_PER * float(maxi(stack_count, 0))


static func ult_speed_mult(elapsed: float) -> float:
	return ULT_SPEED_MULT + ULT_SPEED_RAMP_PER_SEC * maxf(elapsed, 0.0)


static func ball_damage_mult(move_speed: float, has_speed_evo: bool) -> float:
	if not has_speed_evo:
		return 1.0
	return 1.0 + floorf(maxf(move_speed, 0.0) / EVO_BALL_SPEED_PER_PERCENT) / 100.0


static func first_on_path(from: Vector2, dir: Vector2, distance: float, r_a: float, others: Array) -> Array:
	var best: Array = []
	var best_along: float = INF
	for o: Array in others:
		var rel: Vector2 = (o[0] as Vector2) - from
		var along: float = rel.dot(dir)
		var reach: float = r_a + float(o[1]) + BALL_CHAIN_CORRIDOR
		if along <= 0.0 or along > distance + reach:
			continue
		if absf(rel.cross(dir)) > reach:
			continue
		if along < best_along:
			best_along = along
			best = [o[2], maxf(0.0, along - reach)]
	return best


static func push_travel_time(push_distance: float, travel: float, decay: float = 1400.0) -> float:
	if push_distance <= 0.0 or travel <= 0.0:
		return 0.0
	var v0: float = sqrt(2.0 * decay * push_distance)
	var disc: float = v0 * v0 - 2.0 * decay * minf(travel, push_distance)
	return (v0 - sqrt(maxf(disc, 0.0))) / decay


static func burst_damage(attack_power: float, crit_mult: float = 1.0, charge: float = 0.0) -> float:
	return maxf(0.0, attack_power) * (BURST_AP_RATIO + maxf(0.0, charge)) * maxf(1.0, crit_mult)


static func charge_gain(step_dist: float, fast_evo: bool = false) -> float:
	if step_dist <= 0.0 or step_dist > GHOST_TELEPORT_DIST:
		return 0.0
	return path_charge(step_dist, fast_evo)


static func path_charge(dist: float, fast_evo: bool = false) -> float:
	if dist <= 0.0:
		return 0.0
	return dist / GHOST_BASE_SPEED * CHARGE_AP_PER_BASE_SEC * (EVO_CHARGE_SPEED_MULT if fast_evo else 1.0)


static func ult_visual(charge: float) -> float:
	return clampf(charge / ULT_VISUAL_FULL_BONUS, 0.0, 1.0)


static func burst_glow_level(msec_left: int) -> float:
	return clampf(float(msec_left) / (BURST_GLOW_TIME * 1000.0), 0.0, 1.0)


static func glow_step(level: float) -> int:
	return clampi(int(round(level * 10.0)), 0, 10)


static func pack_state(ball: int, empowered: bool, glow: int, ult: int = -1) -> Array:
	return [ball, 1 if empowered else 0, glow, ult]


static func ult_step(active: bool, power: float) -> int:
	return glow_step(power) if active else -1


static func apply_glow(sprite: CanvasItem, level: float, ult: float = -1.0) -> void:
	if sprite == null or not is_instance_valid(sprite):
		return
	var mat: ShaderMaterial = sprite.material as ShaderMaterial
	var ours: bool = mat != null and mat.shader != null and mat.shader.resource_path == GLOW_SHADER_PATH
	if level <= GLOW_START and ult < 0.0:
		if ours:
			sprite.material = null
		return
	if not ours:
		if sprite.material != null:
			return
		var shader: Shader = (load(GLOW_SHADER_PATH) as Shader) if ResourceLoader.exists(GLOW_SHADER_PATH) else null
		if shader == null:
			return
		mat = ShaderMaterial.new()
		mat.shader = shader
		sprite.material = mat
	mat.set_shader_parameter("level", level)
	mat.set_shader_parameter("ult", 1.0 if ult >= 0.0 else 0.0)
	mat.set_shader_parameter("charge", clampf(ult, 0.0, 1.0))


static func zig(rng: RandomNumberGenerator, p0: Vector2, p1: Vector2, step: float, jag: float) -> PackedVector2Array:
	var pts := PackedVector2Array([p0])
	var ln: float = p0.distance_to(p1)
	if ln < 1.0:
		pts.append(p1)
		return pts
	var u: Vector2 = (p1 - p0) / ln
	var nrm := Vector2(-u.y, u.x)
	var d: float = 0.0
	var sgn: float = 1.0 if rng.randf() < 0.5 else -1.0
	while true:
		d += step * rng.randf_range(0.6, 1.4)
		if d >= ln - step * 0.5:
			break
		pts.append(p0 + u * d + nrm * (sgn * jag * rng.randf_range(0.45, 1.0)))
		sgn = -sgn
	pts.append(p1)
	return pts


static func cells_of(pts: PackedVector2Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(pts.size() - 1):
		var x0: int = int(floor(pts[i].x))
		var y0: int = int(floor(pts[i].y))
		var x1: int = int(floor(pts[i + 1].x))
		var y1: int = int(floor(pts[i + 1].y))
		var dx: int = absi(x1 - x0)
		var dy: int = -absi(y1 - y0)
		var sx: int = 1 if x0 < x1 else -1
		var sy: int = 1 if y0 < y1 else -1
		var err: int = dx + dy
		while true:
			var c := Vector2i(x0, y0)
			if out.is_empty() or out[out.size() - 1] != c:
				out.append(c)
			if x0 == x1 and y0 == y1:
				break
			var e2: int = 2 * err
			if e2 >= dy:
				err += dy
				x0 += sx
			if e2 <= dx:
				err += dx
				y0 += sy
	return out


static func dash_keep(i: int, thr: float, salt: float) -> bool:
	return 0.5 + 0.25 * sin(float(i) * 0.61 + salt * 1.7) + 0.25 * sin(float(i) * 0.23 + salt * 2.7 + 1.0) >= thr


const _N4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const _N12: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const PALETTE: Array[Color] = [Color8(92, 54, 8), Color8(204, 136, 20), Color8(250, 208, 52), Color8(255, 240, 140), Color8(255, 255, 232)]


static func stamp_bolt(cells: Dictionary, pix: Array[Vector2i], w: int, taper: int, core_idx: int = 4, outl: bool = true, keep_thr: float = 0.0, salt: float = 0.0) -> void:
	var n: int = pix.size()
	var body: Dictionary = {}
	for i in range(n):
		if keep_thr > 0.0 and not dash_keep(i, keep_thr, salt):
			continue
		var c: Vector2i = pix[i]
		body[c] = core_idx
		if w >= 3 and i >= taper and i < n - taper:
			var wide: bool = w >= 5 and i >= 2 * taper and i < n - 2 * taper
			for o: Vector2i in (_N12 if wide else _N4):
				var q: Vector2i = c + o
				var tone: int = 3 if (w >= 5 and absi(o.x) + absi(o.y) == 1) else 2
				if not body.has(q) or int(body[q]) < tone:
					body[q] = tone
	for i in range(n):
		if keep_thr > 0.0 and not dash_keep(i, keep_thr, salt):
			continue
		body[pix[i]] = core_idx
	if outl:
		var edge: int = 0 if w >= 3 else 1
		for c: Vector2i in body:
			for o: Vector2i in _N4:
				var q: Vector2i = c + o
				if not body.has(q) and not cells.has(q):
					cells[q] = edge
	for c: Vector2i in body:
		cells[c] = body[c]
