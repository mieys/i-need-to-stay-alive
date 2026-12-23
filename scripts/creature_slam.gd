extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const CRACKS := 7
const CRACK_STEP := 6.0
const PEBBLES := 5
const DEBRIS := 10
const PUFFS := 24
const DUST_LIFE := 0.85
const DUST_ALPHA := 0.72
const GRAVITY := 420.0
const BURST_LIFE := 1.3
const SHAKE := 0.3
const WARN_RED := Color8(232, 70, 48)
const FLASH := Color8(255, 246, 222)
const ROCK := {
	1: [Color8(52, 32, 24), Color8(124, 80, 52), Color8(176, 122, 82), Color8(224, 178, 126)],
	2: [Color8(62, 58, 78), Color8(150, 146, 158), Color8(208, 204, 210), Color8(246, 244, 238)],
	3: [Color8(18, 22, 40), Color8(48, 60, 96), Color8(86, 104, 146), Color8(140, 160, 200)],
}
const SHARD := {
	2: [Color8(54, 24, 96), Color8(128, 70, 206), Color8(184, 124, 246), Color8(240, 214, 255)],
	3: [Color8(16, 40, 96), Color8(42, 112, 222), Color8(112, 190, 255), Color8(224, 246, 255)],
}
const CRACK := {1: Color8(58, 36, 24), 2: Color8(66, 44, 104), 3: Color8(22, 18, 34)}
const GLOW := {1: Color8(255, 222, 160), 2: Color8(200, 146, 255), 3: Color8(255, 150, 50)}
const DUST := {
	1: [Color8(240, 222, 184), Color8(204, 174, 128), Color8(146, 116, 82)],
	2: [Color8(252, 253, 255), Color8(214, 224, 238), Color8(150, 166, 194)],
	3: [Color8(244, 246, 252), Color8(196, 206, 226), Color8(120, 134, 168)],
}

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _warn: float = 0.85
var _radius: float = 78.0
var _lvl: int = 1
var _t: float = 0.0
var _burst: float = -1.0
var _hit_done: bool = false
var _cracks: Array = []
var _pebbles: Array = []
var _debris: Array = []
var _puffs: Array = []
var _air: Node2D = null
var _dust: CanvasGroup = null
var _dust_draw: Node2D = null
var _seed: float = 0.0
var _kind: String = "golem_slam"
var _sparks: Array = []
var _follow: bool = true


func _ready() -> void:
	_warn = maxf(float(data.get("warn", 0.85)), 0.0)
	_radius = float(data.get("radius", 78.0))
	_lvl = clampi(int(data.get("lvl", 1)), 1, 3)
	_kind = str(data.get("kind", "golem_slam"))
	_follow = not bool(data.get("fixed", false))
	_seed = randf() * TAU
	_build_cracks()
	for i in range(PEBBLES):
		var a: float = randf() * TAU
		_pebbles.append({"p": Vector2(cos(a), sin(a) * GY) * randf_range(24.0, _radius * 0.62), "ph": randf() * TAU, "r": randf_range(0.9, 1.6)})
	_dust = CanvasGroup.new()
	_dust.z_index = 3
	_dust.visible = false
	add_child(_dust)
	_dust_draw = Node2D.new()
	_dust.add_child(_dust_draw)
	_dust_draw.draw.connect(_draw_dust)
	_air = Node2D.new()
	_air.z_index = 3
	add_child(_air)
	_air.draw.connect(_draw_air)
	EnemyTime.wait(get_tree(), _warn + maxf(BURST_LIFE, DUST_LIFE + 0.1) + 0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())
	if _warn <= 0.0:
		_start_burst()


func _build_cracks() -> void:
	for i in range(CRACKS):
		var a: float = _seed + float(i) / float(CRACKS) * TAU + randf_range(-0.25, 0.25)
		var pts: PackedVector2Array = PackedVector2Array()
		var r: float = 6.0
		var heading: float = a
		pts.append(Vector2(cos(a), sin(a) * GY) * r)
		var reach: float = _radius * randf_range(0.82, 1.02)
		while r < reach:
			heading = a + clampf(heading - a + randf_range(-0.38, 0.38), -0.45, 0.45)
			r += CRACK_STEP
			pts.append(Vector2(cos(heading), sin(heading) * GY) * r)
		var branch: PackedVector2Array = PackedVector2Array()
		if pts.size() > 4:
			var bi: int = pts.size() / 2
			var bh: float = heading + (0.6 if randf() < 0.5 else -0.6)
			var bp: Vector2 = pts[bi]
			branch.append(bp)
			for j in range(3):
				bp += Vector2(cos(bh), sin(bh) * GY) * CRACK_STEP * 0.8
				branch.append(bp)
		_cracks.append({"pts": pts, "branch": branch, "bi": pts.size() / 2})


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _burst < 0.0:
		if AbilitiesScript.caster_disabled(source, data) or (is_instance_valid(source) and source.get("is_dead") == true):
			queue_free()
			return
		if is_instance_valid(source) and _follow:
			global_position = source.global_position
		if _t >= _warn:
			_start_burst()
		queue_redraw()
		_air.queue_redraw()
		return
	_burst += delta
	if authoritative and not _hit_done and _burst >= 0.02:
		_hit_done = true
		_apply_hit()
	for q: Dictionary in _sparks:
		q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
		q["v"] = Vector2(q["v"]) * maxf(0.0, 1.0 - 3.0 * delta) + Vector2(0.0, 140.0 * delta)
	for q: Dictionary in _debris:
		q["t"] = float(q["t"]) + delta
		if float(q["settle"]) > 0.0:
			q["settle"] = float(q["settle"]) + delta
			continue
		q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
		q["vz"] = float(q["vz"]) - GRAVITY * delta
		q["z"] = float(q["z"]) + float(q["vz"]) * delta
		q["rot"] = float(q["rot"]) + float(q["spin"]) * delta
		if float(q["z"]) <= 0.0 and float(q["vz"]) < 0.0:
			q["z"] = 0.0
			if int(q["bounces"]) == 0:
				q["bounces"] = 1
				q["vz"] = -float(q["vz"]) * 0.32
				q["v"] = Vector2(q["v"]) * 0.45
			else:
				q["settle"] = 0.001
	queue_redraw()
	_air.queue_redraw()
	var du: float = clampf(_burst / DUST_LIFE, 0.0, 1.0)
	_dust.visible = du < 1.0
	_dust.modulate.a = DUST_ALPHA * (1.0 - smoothstep(0.4, 1.0, du))
	_dust_draw.queue_redraw()


func _start_burst() -> void:
	_burst = 0.0
	CameraShakeScript.add_at(global_position, SHAKE)
	var shard_pal: bool = SHARD.has(_lvl)
	for i in range(DEBRIS):
		var a: float = _seed * 1.3 + float(i) / float(DEBRIS) * TAU + randf_range(-0.2, 0.2)
		var dir := Vector2(cos(a), sin(a) * GY)
		var dist: float = _radius * randf_range(0.45, 0.95)
		var flight: float = randf_range(0.42, 0.55)
		var vz: float = GRAVITY * flight * 0.5
		_debris.append({"p": dir * 7.0, "v": dir * (dist / flight), "z": 6.0, "vz": vz, "t": 0.0, "bounces": 0, "settle": 0.0,
			"rot": randf() * TAU, "spin": randf_range(-9.0, 9.0), "r": randf_range(1.6, 3.2),
			"crystal": shard_pal and randf() < 0.4})
	for i in range(PUFFS):
		var a: float = _seed + float(i) / float(PUFFS) * TAU + randf_range(-0.1, 0.1)
		var dir := Vector2(cos(a), sin(a) * GY)
		_puffs.append({"p": dir * _radius * randf_range(0.62, 0.8), "dir": dir, "delay": randf_range(0.0, 0.05), "r": randf_range(6.5, 9.0) * clampf(_radius / 78.0, 0.65, 1.0),
			"ph": randf() * TAU})
	if bool(data.get("sparks", false)):
		for i in range(12):
			var a: float = randf() * TAU
			_sparks.append({"p": Vector2(0.0, -4.0), "v": Vector2(cos(a), sin(a) * 0.7 - 0.6) * randf_range(70.0, 150.0), "life": randf_range(0.3, 0.5)})


func _apply_hit() -> void:
	for p in AbilitiesScript.damageable_players(get_tree()):
		var d: Vector2 = (p as Node2D).global_position - global_position
		if Vector2(d.x, d.y / GY).length() <= _radius + AbilitiesScript.TARGET_BODY_RADIUS:
			AbilitiesScript.deal_special_damage(p, damage, source, _kind)


func _crack_len_k() -> float:
	if _burst >= 0.0:
		return 1.0
	return ease(clampf(_t / maxf(_warn, 0.01), 0.0, 1.0), 0.55)


func _draw() -> void:
	var crack_col: Color = CRACK[_lvl]
	var glow_col: Color = GLOW[_lvl]
	var k: float = _crack_len_k()
	var warn_k: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
	var crack_a: float = 1.0
	var glow_a: float = 0.0
	if _burst < 0.0:
		glow_a = (0.25 + 0.55 * warn_k) * (0.75 + 0.25 * sin(_t * 22.0)) if _lvl >= 2 else 0.35 * warn_k
		var pulse: float = 0.5 + 0.5 * sin(_t * lerpf(8.0, 22.0, warn_k))
		D.ground_ring(self, Vector2.ZERO, _radius, 1.0, Color(WARN_RED, 0.35 + 0.4 * pulse), 18, 0.55, _t * 1.2)
		D.ground_disc(self, Vector2.ZERO, _radius * 0.98, Color(WARN_RED, 0.06 + 0.05 * warn_k))
	else:
		var u: float = clampf(_burst / BURST_LIFE, 0.0, 1.0)
		crack_a = 1.0 - smoothstep(0.45, 1.0, u)
		glow_a = 1.0 - smoothstep(0.0, 0.55, u)
		var crater_a: float = 0.32 * (1.0 - smoothstep(0.3, 1.0, u))
		D.ground_disc(self, Vector2.ZERO, _radius * 0.36, Color(ROCK[_lvl][0], crater_a))
		D.ground_disc(self, Vector2.ZERO, _radius * 0.2, Color(ROCK[_lvl][0], crater_a * 0.8))
		var su: float = clampf(_burst / 0.3, 0.0, 1.0)
		if su < 1.0:
			var rr: float = _radius * (0.3 + 0.78 * ease(su, 0.45))
			var fade: float = 1.0 - su
			var dp: Array = DUST[_lvl]
			D.ground_ring(self, Vector2.ZERO, rr, 3.0, Color(dp[2], 0.55 * fade))
			D.ground_ring(self, Vector2.ZERO, rr - TEXEL, 2.0, Color(dp[1], 0.7 * fade))
			D.ground_ring(self, Vector2.ZERO, rr, 1.0, Color(FLASH, 0.9 * fade))
	if crack_a <= 0.01:
		return
	var flash: bool = _burst >= 0.0 and _burst < 0.1 and _lvl >= 2
	for c: Dictionary in _cracks:
		var pts: PackedVector2Array = c["pts"]
		var visible_n: float = float(pts.size() - 1) * k
		for i in range(1, pts.size()):
			if float(i) > visible_n + 1.0:
				break
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			if float(i) > visible_n:
				b = a.lerp(b, visible_n - float(i - 1))
			var taper: float = 1.0 - float(i) / float(pts.size())
			var lit: Color = glow_col
			D.line(self, a + Vector2(0.0, TEXEL), b + Vector2(0.0, TEXEL), Color(lit, glow_a * 0.55 * taper + (0.25 if _lvl == 1 else 0.0) * crack_a), 1)
			D.line(self, a, b, Color(crack_col, crack_a * (0.65 + 0.35 * taper)), 2 if taper > 0.7 else 1)
			if glow_a > 0.02 and _lvl >= 2:
				D.line(self, a, b, Color(lit, glow_a * taper), 1)
			if flash and taper > 0.35:
				D.line(self, a, b, Color(glow_col.lightened(0.35), 0.85 * taper), 1)
		var br: PackedVector2Array = c["branch"]
		if br.size() > 1 and visible_n >= float(int(c["bi"])) + 1.0:
			for i in range(1, br.size()):
				D.line(self, br[i - 1], br[i], Color(crack_col, crack_a * 0.7), 1)
				if glow_a > 0.02 and _lvl >= 2:
					D.px(self, br[i], Color(glow_col, glow_a * 0.6), 1)


func _draw_dust() -> void:
	var dp: Array = DUST[_lvl]
	for pass_i in [2, 1, 0]:
		for q: Dictionary in _puffs:
			var tt: float = _burst - float(q["delay"])
			if tt <= 0.0:
				continue
			var u: float = clampf(tt / DUST_LIFE, 0.0, 1.0)
			var grow: float = ease(clampf(tt / 0.16, 0.0, 1.0), 0.4)
			var r: float = float(q["r"]) * (0.35 + 0.65 * grow) * (1.0 - 0.45 * smoothstep(0.5, 1.0, u)) * (1.0 + 0.05 * sin(tt * 9.0 + float(q["ph"])))
			var c: Vector2 = Vector2(q["p"]) + Vector2(q["dir"]) * 18.0 * sqrt(u) - Vector2(0.0, 5.0 + 8.0 * u)
			match pass_i:
				2:
					D.disc(_dust_draw, c + Vector2(0.0, 1.2) * TEXEL, r, dp[2])
				1:
					D.disc(_dust_draw, c - Vector2(0.0, 0.4) * TEXEL, r * 0.92, dp[1])
				0:
					if c.y < -2.0:
						D.disc(_dust_draw, c - Vector2(r * 0.2, r * 0.45) * TEXEL, r * 0.5, dp[0])


func _draw_air() -> void:
	var rock: Array = ROCK[_lvl]
	if _burst < 0.0:
		var warn_k: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
		for q: Dictionary in _pebbles:
			var hop: float = absf(sin(_t * 24.0 + float(q["ph"]))) * 2.6 * warn_k
			var p: Vector2 = Vector2(q["p"])
			D.px(_air, p + Vector2(0.0, TEXEL), Color(rock[0], 0.35 * warn_k), 1)
			D.disc(_air, p - Vector2(0.0, hop), float(q["r"]), rock[1])
			D.px(_air, p - Vector2(0.0, hop + TEXEL * 0.5), rock[2], 1)
		return
	for q: Dictionary in _debris:
		var fade: float = 1.0 - clampf(float(q["settle"]) / 0.35, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var p: Vector2 = Vector2(q["p"])
		var shadow_r: float = maxf(float(q["r"]) - float(q["z"]) * 0.03, 0.8)
		D.disc(_air, p + Vector2(0.0, 0.5) * TEXEL, shadow_r, Color(0.05, 0.04, 0.05, 0.28 * fade), GY)
		var pal: Array = SHARD[_lvl] if bool(q["crystal"]) else rock
		if fade < 1.0:
			pal = [Color(pal[0], fade), Color(pal[1], fade), Color(pal[2], fade), Color(pal[3], fade)]
		D.chunk(_air, p - Vector2(0.0, float(q["z"])), float(q["r"]), float(q["rot"]), pal, bool(q["crystal"]))
	for q: Dictionary in _sparks:
		var u: float = _burst / float(q["life"])
		if u >= 1.0:
			continue
		var p: Vector2 = Vector2(q["p"])
		var v: Vector2 = Vector2(q["v"])
		var tail: Vector2 = p - v.normalized() * minf(v.length() * 0.03, 5.0)
		D.tapered_line(_air, p, tail, Color(Color8(255, 236, 170), 1.0 - u), Color(GLOW[_lvl], 0.0), 1)
