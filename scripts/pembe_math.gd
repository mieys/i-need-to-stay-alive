extends RefCounted


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const EnemyAimScript := preload("res://scripts/enemy_aim.gd")

const CHAR_ID := 16
const WALL_SKILL_ID := 54
const FLIGHT_SKILL_ID := 55
const R_SKILL_ID := 56

const CHAR_TEXEL := 2.2368375 * EntityScale.SIZE
const WORLD_TEXEL := CHAR_TEXEL * 0.5
const FEET_LOCAL := Vector2(0, 30)

const RAMP: Array[Color] = [Color8(178, 52, 128), Color8(232, 104, 182), Color8(250, 150, 210), Color8(255, 204, 234)]
const C_ROSE := Color8(150, 40, 100)
const C_DEEP := Color8(200, 70, 145)
const C_MID := Color8(240, 120, 190)
const C_LITE := Color8(252, 168, 216)
const C_PALE := Color8(255, 210, 236)
const C_WHITE := Color8(255, 244, 251)
const LIGHT_COLOR := Color(1.0, 0.6, 0.86)

const Q_MAX_CHARGES := 3
const Q_RECHARGE := 8.0
const WALL_LIFE := 10.0
const WALL_DAMAGE_RATIO := 1.5
const WALL_HP_RATIO := 4.0
const WALL_TRAVEL := 0.45
const WALL_D0 := 10.0
const WALL_D1 := 44.0
const WALL_REACH_MAX := 300.0
const WALL_CHARGE_TIME := 1.5
const WALL_COST_MAX_MULT := 3.0
const WALL_TRAVEL_MAX := 0.95
const WALL_REACH_STEP := 8.0
const WALL_AIM_SETTLE := 0.06
const WALL_HOLD_PREFIX := "wallhold_"
const WALL_HOLD_HAND := {"down": Vector2(33.0, 38.5), "left": Vector2(18.0, 42.5), "right": Vector2(30.0, 42.5), "up": Vector2(15.0, 38.5)}
const WALL_HL0 := 5.0
const WALL_HL1 := 48.0
const WALL_H0 := 8.0
const WALL_H1 := 26.0
const WALL_ZB0 := 13.0
const WALL_THICK := 7.0
const WALL_KNOCKBACK := 300.0
const WALL_END_GRIP := 0.6
const WALL_BLOCK_TIME := 2.0
const WALL_BLOCK_FACE := 0.8
const WALL_PROXY_SPACING := 26.0
const WALL_EXPIRE_TIME := 0.5
const WALL_BREAK_FLASH := 0.06
const WALL_SHARD_FADE := 0.3
const WALL_SHARD_GRAVITY := 400.0
const WALL_SHARD_LAND_K := 0.7
const WALL_SHARD_COLS := 9
const WALL_SHARD_ROWS := 2
const WALL_SHARD_CHIPS := 12
const WALL_SHARD_MAX := 48
const WALL_SHARD_BACK_CHANCE := 0.88
const WALL_SHARD_OPEN := 0.12
const WALL_SHARD_FLAT := 0.6
const WALL_SHARD_MIN_SPEED := 0.8
const WALL_HIT_FLASH := 0.1
const WALL_CRACK_STEP := 0.2

const P_INTERVAL := 45.0
const P_ARMOR_RATIO := 2.0


static func armor_absorb(armor: float, amount: float) -> Vector2:
	var used: float = minf(maxf(armor, 0.0), maxf(amount, 0.0))
	return Vector2(maxf(armor, 0.0) - used, maxf(amount, 0.0) - used)


static func shield_bar_split(shield: float, shield_max: float, armor: float) -> Vector2:
	var span: float = maxf(shield_max, shield + maxf(armor, 0.0))
	if span <= 0.0:
		return Vector2.ZERO
	return Vector2(clampf((shield + maxf(armor, 0.0)) / span, 0.0, 1.0), clampf(shield / span, 0.0, 1.0))


static func ease_out(s: float) -> float:
	s = clampf(s, 0.0, 1.0)
	return 1.0 - pow(1.0 - s, 3.0)


static func wall_reach_k(reach: float) -> float:
	return clampf((reach - WALL_D1) / (WALL_REACH_MAX - WALL_D1), 0.0, 1.0)


static func wall_reach_at(hold_time: float) -> float:
	return lerpf(WALL_D1, WALL_REACH_MAX, clampf(hold_time / WALL_CHARGE_TIME, 0.0, 1.0))


static func wall_cost_mult(reach: float) -> float:
	return lerpf(1.0, WALL_COST_MAX_MULT, wall_reach_k(reach))


static func wall_reach_for_cost_mult(mult: float) -> float:
	return lerpf(WALL_D1, WALL_REACH_MAX, clampf((mult - 1.0) / (WALL_COST_MAX_MULT - 1.0), 0.0, 1.0))


static func wall_travel_time(reach: float) -> float:
	return lerpf(WALL_TRAVEL, WALL_TRAVEL_MAX, wall_reach_k(reach))


static func wall_open_reach(feet: Vector2, d: Vector2, want: float) -> float:
	var n: Vector2 = wall_normal(d)
	var r: float = WALL_D1 + WALL_REACH_STEP
	var open: float = WALL_D1
	while open < want:
		r = minf(r, want)
		var blocked: int = 0
		for side: float in [-0.5, 0.0, 0.5]:
			if GameManager.is_position_blocked_by_walls(feet + (d * r + n * (WALL_HL1 * side)) * WORLD_TEXEL):
				blocked += 1
		if blocked >= 2:
			return open
		open = r
		r += WALL_REACH_STEP
	return maxf(WALL_D1, minf(open, want))


static func wall_shape(e: float, dist_k: float = -1.0, reach: float = WALL_D1) -> Dictionary:
	return {
		"dist": WALL_D0 + (reach - WALL_D0) * (e if dist_k < 0.0 else dist_k),
		"hl": WALL_HL0 + (WALL_HL1 - WALL_HL0) * e,
		"h": WALL_H0 + (WALL_H1 - WALL_H0) * e,
		"zb": WALL_ZB0 * (1.0 - e),
	}


static func wall_normal(d: Vector2) -> Vector2:
	var n := Vector2(-d.y, d.x)
	if n.x < 0.0 or (absf(n.x) < 1e-6 and n.y < 0.0):
		n = -n
	return n


static func wall_cover(q: Vector2, d: Vector2, n: Vector2, hl: float, h: float, zb: float, thick: float) -> int:
	var g0: float = -1e9
	var g1: float = 1e9
	for pair: Array in [[d, thick * 0.5], [n, hl]]:
		var a: Vector2 = pair[0]
		var w: float = pair[1]
		if absf(a.y) > 1e-4:
			var lo: float = (-w - a.x * q.x) / a.y
			var hi: float = (w - a.x * q.x) / a.y
			g0 = maxf(g0, minf(lo, hi))
			g1 = minf(g1, maxf(lo, hi))
		elif absf(a.x * q.x) > w:
			return 0
	var big0: float = g0 - q.y
	var big1: float = g1 - q.y
	var z0: float = maxf(big0, zb)
	var z1: float = minf(big1, zb + h)
	if not (z1 >= z0 and big1 >= big0):
		return 0
	return 2 if big1 >= zb + h else 1


static func wall_footprint_column(x: float, d: Vector2, n: Vector2, hl: float, thick: float) -> Vector2:
	var g0: float = -1e9
	var g1: float = 1e9
	for pair: Array in [[d, thick * 0.5], [n, hl]]:
		var a: Vector2 = pair[0]
		var w: float = pair[1]
		if absf(a.y) > 1e-4:
			var lo: float = (-w - a.x * x) / a.y
			var hi: float = (w - a.x * x) / a.y
			g0 = maxf(g0, minf(lo, hi))
			g1 = minf(g1, maxf(lo, hi))
		elif absf(a.x * x) > w:
			return Vector2(1.0, -1.0)
	return Vector2(g0, g1)


static func wall_hides_feet(rel: Vector2, half_w: float, d: Vector2, n: Vector2, hl: float, h: float, zb: float, thick: float) -> bool:
	for i in range(5):
		var x: float = rel.x + half_w * (float(i) * 0.5 - 1.0)
		var g: Vector2 = wall_footprint_column(x, d, n, hl, thick)
		if g.x > g.y:
			continue
		if rel.y < g.y and rel.y > g.x - zb - h:
			return true
	return false


static func wall_hp(damage_bonus: float, thick: bool = false) -> float:
	return maxf(1.0, damage_bonus * WALL_HP_RATIO * (EVO_Q_HP_MULT if thick else 1.0))


const EVO_Q_HP_MULT := 3.0 / 2.0
const EVO_Q_DAMAGE_RATIO := 2.2
const EVO_Q_BLAST_RATIO := 2.0
const EVO_Q_BLAST_STUN := 1.0
const EVO_Q_BLAST_PAD := 34.0
const EVO_Q_BLAST_TIME := 0.4
const EVO_Q_SWEEP_STUN := 0.75
const EVO_Q_AMP := 0.15


const E_DURATION := 6.0
const E_COOLDOWN := 18.0
const E_SPEED_BONUS := 0.30
const E_BLADE_RATIO := 0.30
const E_SALVO := 0.3
const E_SALVO_MIN := 0.12
const E_SALVO_SHOTS := 3
const E_SALVO_GAP := 0.05
const E_SALVO_FIRST := 0.15
const E_RANGE := 280.0
const E_BLADE_SPEED := 900.0
const E_BLADE_MIN_TIME := 0.12
const E_BLADE_MAX_TIME := 0.32
const E_HOVER := 6.0
const FLY_ANIM_PREFIX := "fly_"
const FLY_HOVER_PREFIX := "flyh_"
const FLY_FEET_CELL := Vector2(24, 56)
const E_PUSH_FPS := 20.0
const E_PUSH_FRAMES := 4
const E_PUSH_LEAD := 0.05
const E_HOVER_FPS := 8.0
const DISC_POS := {"down": Vector2(0.5, -5.5), "left": Vector2(-0.5, -5.5), "right": Vector2(0.5, -5.5), "up": Vector2(-0.5, -5.5)}
const DISC_R := Vector2(12.0, 4.5)
const DISC_THICK := 1.0
const DISC_SHADOW_SCALE := Vector2(1.3, 1.25)
const DISC_SHADOW_DROP := 4.0
const DISC_IN := 0.24
const DISC_OUT := 0.2
const DISC_TRAIL_N := 14
const DISC_TRAIL_SPAN := 0.5
const DISC_TRAIL_W := 10.0
const DISC_TRAIL_SQUASH := 1.9
const HANDS := {
	"down": [Vector2(-10, -19), Vector2(10, -25)],
	"left": [Vector2(-8, -21), Vector2(-8, -21)],
	"right": [Vector2(7, -21), Vector2(7, -21)],
	"up": [Vector2(9, -19), Vector2(-11, -25)],
}
const FLY_BOB := [0, 1, 1, 1, 0, -1, -1, -1]

const E_FOCUS_TIME := 2.0
const E_PRISON_TIME := 3.0
const E_PRISON_BOSS_MULT := 2.0
const E_PRISON_LIFT := 9.0
const EVO_E_WEAPON_TRUE := 0.10
const WEAPON_GLOW := Color(1.0, 0.68, 0.88, 0.8)
const EVO_E_ECHO_PAD := 4.0
const EVO_E_KILL_HEAL := 0.01
const EVO_E_HEAL_CAP := 0.15
const EVO_E_FLY_DR := 0.20
const EVO_R_FEAR_TIME := 3.0
const EVO_R_TINT := 0.14


static func is_priority_target(e: Variant) -> bool:
	return is_instance_valid(e) and (e.get("is_elite") == true or e.get("is_boss") == true)


const R_DURATION := 8.0
const R_COOLDOWN := 130.0
const R_TICK := 0.5
const R_FIRST_TICK := 0.6
const R_DAMAGE_RATIO := 2.2
const EVO_R_PUSH := 40.0
const EVO_R_CD_MULT := 100.0 / 130.0
const R_TURN_RATE := deg_to_rad(50.0)
const R_HOVER := 14.0
const R_BEAM_W := 32.0
const R_SHAKE := 0.32
const R_BEAM_LEN := 2600.0
const R_HIT_PAD := 6.0
const R_RIN_TIME := 0.35
const R_GROW := 0.12
const R_FADE := 0.3
const RFORM_PREFIX := "rform_"
const RIN_PREFIX := "rin_"
const ROUT_PREFIX := "rout_"
const CHEST := {"down": Vector2(0, -27), "left": Vector2(-3, -27), "right": Vector2(3, -27), "up": Vector2(0, -27)}


static func is_pembe(char_id: int) -> bool:
	return char_id == CHAR_ID


static func fly_clip(facing: String, pushing: bool) -> String:
	return (FLY_ANIM_PREFIX if pushing else FLY_HOVER_PREFIX) + facing


static func is_fly_clip(clip: String) -> bool:
	return clip.begins_with(FLY_ANIM_PREFIX) or clip.begins_with(FLY_HOVER_PREFIX)


static func is_push_clip(clip: String) -> bool:
	return clip.begins_with(FLY_ANIM_PREFIX)


static func push_speed(salvo_iv: float) -> float:
	return maxf(1.0, float(E_PUSH_FRAMES) / E_PUSH_FPS / maxf(0.01, salvo_iv * 0.85))


static func push_time(salvo_iv: float) -> float:
	return float(E_PUSH_FRAMES) / E_PUSH_FPS / push_speed(salvo_iv)


static func fly_point(p: Vector2, bob: int) -> Vector2:
	return FLY_FEET_CELL + p + Vector2(0.5, 0.5 - bob)


static func disc_grow(age: float) -> float:
	var s: float = clampf(age / DISC_IN, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * s * s * s + 1.2 * s * s


static func salvo_interval(fire_rate_mult: float) -> float:
	return clampf(E_SALVO * fire_rate_mult, E_SALVO_MIN, E_SALVO * 2.0)


static func aim_facing(v: Vector2, cur: String) -> String:
	if v.length_squared() < 0.0001:
		return cur
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	var hx: String = "right" if v.x > 0.0 else "left"
	var vy: String = "down" if v.y > 0.0 else "up"
	if ax > ay * 1.25:
		return hx
	if ay > ax * 1.25:
		return vy
	if cur == hx or cur == vy:
		return cur
	return hx if ax >= ay else vy


static func blade_flight_time(dist: float) -> float:
	return clampf(dist / E_BLADE_SPEED, E_BLADE_MIN_TIME, E_BLADE_MAX_TIME)


static func facing_of_angle(a: float) -> String:
	var v := Vector2.from_angle(a)
	if absf(v.x) >= absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


static func chest_offset(facing: String) -> Vector2:
	return FEET_LOCAL * 0.5 + (CHEST.get(facing, Vector2(0, -27)) as Vector2) * WORLD_TEXEL


static func beam_targets(tree: SceneTree, origin: Vector2, a: float, half_w: float) -> Array:
	var d := Vector2.from_angle(a)
	var r: float = maxf(80.0, half_w + 60.0)
	var end: Vector2 = origin + d * R_BEAM_LEN
	var seen: Dictionary = {}
	var out: Array = []
	var s: float = 0.0
	while s <= R_BEAM_LEN + r:
		for e in EnemyQueryScript.candidates(tree, origin + d * s, r + EnemyAimScript.MAX_LIFT):
			if not is_instance_valid(e) or e.get("is_dead") == true:
				continue
			var id: int = (e as Object).get_instance_id()
			if seen.has(id):
				continue
			seen[id] = true
			var n := e as Node2D
			var feet: float = (body_center(n) - origin).dot(d)
			var chest: float = feet - EnemyAimScript.lift(n) * d.y
			if maxf(feet, chest) < -half_w or minf(feet, chest) > R_BEAM_LEN:
				continue
			var br: float = float(e.get("_body_radius")) if e.get("_body_radius") != null else 12.0
			if EnemyAimScript.segment_distance(n, origin, end) <= half_w + R_HIT_PAD + br * 0.5:
				out.append(e)
		s += r * 1.6
	return out


static func aim_point(e: Node2D) -> Vector2:
	return EnemyAimScript.point(e)


static func body_center(e: Node2D) -> Vector2:
	return e.global_position
