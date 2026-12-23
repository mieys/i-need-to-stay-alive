extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const TEXEL := D.TEXEL
const MOTES := 7
const ARC_TIME := 0.42
const ARC_STAGGER := 0.09
const ARC_MAX := 42.0
const SHAKE := 0.3
const BLOOD := Color8(150, 24, 20)
const HOT := Color8(255, 104, 64)
const CREAM := Color8(255, 230, 196)
const EMBER := Color8(255, 150, 70)
const DUST := [Color8(232, 214, 176), Color8(190, 164, 122), Color8(136, 110, 80)]

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _warn: float = 0.55
var _radius: float = 240.0
var _speed: float = 520.0
var _t: float = 0.0
var _seed: float = 0.0
var _head: float = -34.0
var _owner_ref: Node2D = null
var _air: Node2D = null
var _fired: bool = false
var _cancelled: bool = false
var _dust: Array = []


func _ready() -> void:
	_warn = maxf(float(data.get("warn", 0.55)), 0.05)
	_radius = float(data.get("radius", 240.0))
	_speed = maxf(float(data.get("speed", 520.0)), 60.0)
	_seed = randf() * TAU
	var o: Node2D = _owner_node()
	_head = D.head_offset(o, -34.0) + 6.0
	_air = Node2D.new()
	_air.z_index = 11
	add_child(_air)
	_air.draw.connect(_draw_air)
	EnemyTime.wait(get_tree(), _warn + _radius / _speed + 1.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _owner_node() -> Node2D:
	if is_instance_valid(source):
		return source
	if is_instance_valid(_owner_ref):
		return _owner_ref
	var id: int = int(data.get("src", 0))
	if id > 0 and not authoritative:
		_owner_ref = NetworkManager.find_enemy_by_net_id(id) as Node2D
	return _owner_ref if is_instance_valid(_owner_ref) else null


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if not _fired and not _cancelled:
		var o: Node2D = _owner_node()
		if o == null or o.get("is_dead") == true or AbilitiesScript.caster_disabled(source, data):
			_cancelled = true
			queue_free()
			return
		global_position = o.global_position
		if _t >= _warn:
			_fire()
	for i in range(_dust.size() - 1, -1, -1):
		var q: Dictionary = _dust[i]
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= float(q["life"]):
			_dust.remove_at(i)
			continue
		var v: Vector2 = q["v"]
		q["p"] = Vector2(q["p"]) + v * delta
		q["v"] = v * maxf(0.0, 1.0 - 4.0 * delta)
	queue_redraw()
	_air.queue_redraw()


func _fire() -> void:
	_fired = true
	CameraShakeScript.add_at(global_position, SHAKE)
	for i in range(12):
		var a: float = _seed + float(i) / 12.0 * TAU + randf_range(-0.12, 0.12)
		var dir := Vector2(cos(a), sin(a) * D.GROUND_Y)
		_dust.append({"p": dir * 14.0, "v": dir * randf_range(70.0, 110.0) + Vector2(0.0, -6.0), "t": 0.0, "life": randf_range(0.5, 0.7),
			"r0": 2.2, "r1": 4.0})


func _shout_t() -> float:
	return _t - _warn


func _draw() -> void:
	if not _fired:
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		var r: float = lerpf(34.0, 12.0, ease(k, 0.6))
		D.ground_ring(self, Vector2.ZERO, r, 2.0, Color(BLOOD, 0.25 + 0.5 * k))
		D.ground_ring(self, Vector2.ZERO, r - 3.0, 1.0, Color(HOT, 0.2 + 0.5 * k), 10, 0.5, _t * 3.0)
		return
	var st: float = _shout_t()
	for w in range(2):
		var tt: float = st - 0.1 * w
		if tt <= 0.0:
			continue
		var rr: float = 14.0 + _speed * tt
		if rr > _radius + 8.0:
			continue
		var u: float = clampf(rr / _radius, 0.0, 1.0)
		var al: float = (1.0 - u * u) * (1.0 if w == 0 else 0.55)
		var thick: float = lerpf(4.0, 2.0, u)
		D.ground_ring(self, Vector2.ZERO, rr, thick, Color(BLOOD, 0.55 * al))
		D.ground_ring(self, Vector2.ZERO, rr - TEXEL, maxf(thick - 2.0, 1.0), Color(HOT, 0.65 * al))
		D.ground_ring(self, Vector2.ZERO, rr, 1.0, Color(CREAM, 0.85 * al))
	var ground_fade: float = 1.0 - clampf(st / 0.5, 0.0, 1.0)
	if ground_fade > 0.0:
		D.ground_disc(self, Vector2.ZERO, 20.0 * (0.6 + 0.4 * ground_fade), Color(BLOOD, 0.18 * ground_fade))
	for q: Dictionary in _dust:
		var uu: float = float(q["t"]) / float(q["life"])
		var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(uu)) * (1.0 - smoothstep(0.6, 1.0, uu) * 0.8)
		var a: float = 0.8 * (1.0 - smoothstep(0.5, 1.0, uu))
		D.disc(self, Vector2(q["p"]), r, Color(DUST[2], a))
	for q: Dictionary in _dust:
		var uu: float = float(q["t"]) / float(q["life"])
		var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(uu)) * (1.0 - smoothstep(0.6, 1.0, uu) * 0.8)
		var a: float = 0.8 * (1.0 - smoothstep(0.5, 1.0, uu))
		D.disc(self, Vector2(q["p"]) - Vector2(0.0, r * 0.2) * TEXEL, r * 0.84, Color(DUST[1], a))
		if r >= 2.0:
			D.disc(self, Vector2(q["p"]) - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.42, Color(DUST[0], a))


func _draw_air() -> void:
	var head := Vector2(0.0, _head)
	if not _fired:
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		for i in range(MOTES):
			var phase: float = float(i) / float(MOTES)
			var life: float = fposmod(k * 1.6 + phase, 1.0)
			var a: float = _seed + phase * TAU + life * 2.4
			var rad: float = lerpf(26.0, 3.0, ease(life, 0.5))
			var p: Vector2 = head + Vector2(cos(a), sin(a) * 0.7) * rad
			var al: float = smoothstep(0.0, 0.25, life) * (0.5 + 0.5 * k)
			D.px(_air, p, Color(BLOOD, al), 2)
			D.px(_air, p, Color(EMBER if life < 0.7 else CREAM, al), 1)
		if k > 0.75:
			var fl: float = (k - 0.75) / 0.25
			D.disc(_air, head, 1.5 + 2.0 * fl, Color(HOT, 0.35 * fl))
			D.disc(_air, head, 0.8 + 1.0 * fl, Color(CREAM, 0.7 * fl))
		return
	var st: float = _shout_t()
	if st < 0.12:
		var f: float = 1.0 - st / 0.12
		D.disc(_air, head, 4.0 * f + 1.0, Color(CREAM, 0.9 * f))
	for i in range(3):
		var tt: float = st - ARC_STAGGER * float(i)
		if tt <= 0.0 or tt >= ARC_TIME:
			continue
		var u: float = tt / ARC_TIME
		var r: float = lerpf(7.0, ARC_MAX, ease(u, 0.55))
		var fade: float = 1.0 - smoothstep(0.5, 1.0, u)
		var n: int = maxi(int(TAU * r / (TEXEL * 1.1)), 16)
		var spin: float = _seed + float(i) * 0.7 + u * 0.4
		for j in range(n):
			var a: float = float(j) / float(n) * TAU
			var seg: float = fposmod((a + spin) / TAU * 4.0, 1.0)
			if seg > 0.62:
				continue
			var taper: float = sin(seg / 0.62 * PI)
			var p: Vector2 = head + Vector2(cos(a), sin(a) * 0.62) * r
			if taper > 0.55:
				D.px(_air, p + Vector2(cos(a), sin(a) * 0.62) * TEXEL, Color(BLOOD, 0.8 * fade), 1)
			D.px(_air, p, Color(CREAM if taper > 0.35 else HOT, fade * (0.45 + 0.55 * taper)), 1)
