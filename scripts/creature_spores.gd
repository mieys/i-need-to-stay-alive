extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const RING_PUFFS := 9
const INNER_PUFFS := 4
const MOTES := 12
const GROW := 0.18
const HOLD := 0.42
const DISSOLVE := 0.7
const SAC_Y := -7.0
const CLOUD_ALPHA := 0.78
const WARN_COL := Color8(232, 96, 116)
const CAP := [Color8(92, 22, 26), Color8(196, 46, 40), Color8(236, 96, 78), Color8(255, 244, 232)]
const CLOUD := [Color8(255, 248, 230), Color8(242, 210, 198), Color8(196, 124, 136)]
const MOTE_CORE := Color8(255, 252, 238)
const MOTE_ARM := Color8(238, 150, 162)

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _warn: float = 0.5
var _radius: float = 46.0
var _t: float = 0.0
var _burst: float = -1.0
var _hit_done: bool = false
var _seed: float = 0.0
var _puffs: Array = []
var _motes: Array = []
var _leaks: Array = []
var _air: Node2D = null
var _cloud: CanvasGroup = null
var _cloud_draw: Node2D = null


func _ready() -> void:
	add_to_group(AbilitiesScript.SPORE_BURST_GROUP)
	_warn = maxf(float(data.get("warn", 0.5)), 0.0)
	_radius = float(data.get("radius", 46.0))
	_seed = randf() * TAU
	for i in range(RING_PUFFS):
		var a: float = _seed + float(i) / float(RING_PUFFS) * TAU + randf_range(-0.15, 0.15)
		var d: float = _radius * randf_range(0.44, 0.52)
		_puffs.append({"p": Vector2(cos(a) * d, sin(a) * d * GY - 4.0), "r": randf_range(8.0, 9.6), "ph": randf() * TAU})
	for i in range(INNER_PUFFS):
		var a2: float = _seed + 0.4 + float(i) / float(INNER_PUFFS) * TAU
		var d2: float = _radius * 0.18
		_puffs.append({"p": Vector2(cos(a2) * d2, sin(a2) * d2 * GY - 7.0), "r": randf_range(9.5, 11.0), "ph": randf() * TAU})
	_puffs.append({"p": Vector2(0.0, -11.0), "r": 10.5, "ph": randf() * TAU})
	for i in range(MOTES):
		var a3: float = randf() * TAU
		var v := Vector2(cos(a3), sin(a3) * GY) * randf_range(28.0, 60.0) + Vector2(0.0, -randf_range(8.0, 22.0))
		_motes.append({"p": Vector2(0.0, -6.0), "v": v, "life": randf_range(0.8, 1.2), "ph": randf() * TAU})
	_cloud = CanvasGroup.new()
	_cloud.z_index = 1
	_cloud.visible = false
	add_child(_cloud)
	_cloud_draw = Node2D.new()
	_cloud.add_child(_cloud_draw)
	_cloud_draw.draw.connect(_draw_cloud)
	_air = Node2D.new()
	_air.z_index = 1
	add_child(_air)
	_air.draw.connect(_draw_air)
	EnemyTime.wait(get_tree(), _warn + GROW + HOLD + DISSOLVE + 0.6).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _burst < 0.0:
		if randf() < delta * 14.0:
			_leaks.append({"p": Vector2(randf_range(-3.0, 3.0), SAC_Y - 4.0), "t": 0.0})
		if _t >= _warn:
			_burst = 0.0
	else:
		_burst += delta
		if authoritative and not _hit_done and _burst >= 0.04:
			_hit_done = true
			_apply_hit()
		for q: Dictionary in _motes:
			q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
			q["v"] = Vector2(q["v"]) * maxf(0.0, 1.0 - 2.2 * delta) + Vector2(0.0, -6.0 * delta)
	for i in range(_leaks.size() - 1, -1, -1):
		_leaks[i]["t"] = float(_leaks[i]["t"]) + delta
		_leaks[i]["p"] = Vector2(_leaks[i]["p"]) + Vector2(0.0, -14.0 * delta)
		if float(_leaks[i]["t"]) > 0.45:
			_leaks.remove_at(i)
	queue_redraw()
	_air.queue_redraw()
	if _burst >= 0.0:
		var diss: float = _dissolve()
		_cloud.visible = diss < 1.0
		_cloud.modulate.a = CLOUD_ALPHA * (1.0 - smoothstep(0.55, 1.0, diss))
		_cloud_draw.queue_redraw()


func _dissolve() -> float:
	return clampf((_burst - GROW - HOLD) / DISSOLVE, 0.0, 1.0)


func _apply_hit() -> void:
	for p in AbilitiesScript.damageable_players(get_tree()):
		var d: Vector2 = (p as Node2D).global_position - global_position
		if Vector2(d.x, d.y / GY).length() <= _radius + AbilitiesScript.TARGET_BODY_RADIUS:
			AbilitiesScript.deal_special_damage(p, damage, source, "spore_burst")


func _draw() -> void:
	if _burst >= 0.0:
		var u: float = clampf(_burst / (GROW + HOLD + DISSOLVE), 0.0, 1.0)
		D.ground_disc(self, Vector2.ZERO, _radius * 0.85, Color(CLOUD[2], 0.16 * (1.0 - u)))
		return
	var k: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(_t * lerpf(10.0, 26.0, k))
	D.ground_ring(self, Vector2.ZERO, _radius, 1.0, Color(WARN_COL, 0.3 + 0.35 * pulse), 14, 0.55, _t * 2.0)
	D.ground_disc(self, Vector2.ZERO, _radius * (0.3 + 0.7 * k), Color(WARN_COL, 0.07 + 0.06 * k))


func _draw_cloud() -> void:
	var grow: float = ease(clampf(_burst / GROW, 0.0, 1.0), 0.4)
	var diss: float = _dissolve()
	var shrink: float = 1.0 - ease(diss, 1.6)
	if shrink <= 0.02:
		return
	var lift: float = -8.0 * diss
	var spread: float = 0.35 + 0.65 * grow + 0.12 * diss
	for pass_i in [2, 1, 0]:
		for q: Dictionary in _puffs:
			var breathe: float = 1.0 + 0.06 * sin(_burst * 7.0 + float(q["ph"]))
			var c: Vector2 = Vector2(q["p"]) * spread + Vector2(0.0, lift)
			var r: float = float(q["r"]) * (0.45 + 0.55 * grow) * shrink * breathe
			match pass_i:
				2:
					D.disc(_cloud_draw, c + Vector2(0.0, 1.5) * TEXEL, r, CLOUD[2])
				1:
					D.disc(_cloud_draw, c - Vector2(0.0, 0.5) * TEXEL, r * 0.94, CLOUD[1])
				0:
					if c.y < -6.0 and r >= 4.0:
						D.disc(_cloud_draw, c - Vector2(r * 0.18, r * 0.42) * TEXEL, r * 0.55, CLOUD[0])


func _draw_air() -> void:
	if _burst < 0.0:
		_draw_sac()
		return
	for q: Dictionary in _motes:
		var u: float = _burst / float(q["life"])
		if u >= 1.0:
			continue
		var p: Vector2 = Vector2(q["p"])
		var a: float = 1.0 - smoothstep(0.55, 1.0, u)
		var big: bool = sin(_burst * 16.0 + float(q["ph"])) > -0.2
		if big:
			D.px(_air, p + Vector2(TEXEL, 0.0), Color(MOTE_ARM, a), 1)
			D.px(_air, p - Vector2(TEXEL, 0.0), Color(MOTE_ARM, a), 1)
			D.px(_air, p + Vector2(0.0, TEXEL), Color(MOTE_ARM, a), 1)
			D.px(_air, p - Vector2(0.0, TEXEL), Color(MOTE_ARM, a), 1)
		D.px(_air, p, Color(MOTE_CORE, a), 1)


func _draw_sac() -> void:
	var k: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
	var r: float = lerpf(2.5, 5.5, ease(k, 0.6))
	var wob: float = sin(_t * lerpf(18.0, 40.0, k)) * 0.14 * (0.4 + k)
	var rx: float = r * (1.0 + wob)
	var ry: float = r * (1.0 - wob)
	var c := Vector2(0.0, SAC_Y - ry * 0.4)
	D.disc(_air, c, rx + 1.0, CAP[0], (ry + 1.0) / (rx + 1.0))
	D.disc(_air, c, rx, CAP[1], ry / rx)
	D.disc(_air, c - Vector2(rx * 0.3, ry * 0.35) * TEXEL, rx * 0.5, CAP[2], ry / rx)
	for s: Vector2 in [Vector2(-0.45, -0.3), Vector2(0.35, -0.45), Vector2(0.5, 0.2), Vector2(-0.15, 0.35)]:
		D.px(_air, c + Vector2(s.x * rx, s.y * ry) * TEXEL, CAP[3], 1 if r < 4.5 else 2)
	for q: Dictionary in _leaks:
		D.px(_air, Vector2(q["p"]), Color(MOTE_CORE, 1.0 - float(q["t"]) / 0.45), 1)
