extends Node2D


const D := preload("res://scripts/creature_fx_draw.gd")
const TEXEL := D.TEXEL
const STEAM_EVERY := 0.42
const KICK_EVERY := 0.07
const EYE_TRAIL := 9
const STEAM := [Color8(255, 176, 156), Color8(218, 72, 58), Color8(122, 26, 26)]
const RAGE_RAY := Color8(255, 96, 60)
const RAGE_CORE := Color8(255, 232, 200)
const EYE := Color8(255, 96, 60)
const EYE_CORE := Color8(255, 226, 210)
const STREAK := Color8(236, 240, 246)
const KICK := [Color8(226, 214, 192), Color8(176, 160, 136), Color8(120, 104, 86)]

var _kind: String = ""
var _dur: float = 0.0
var _t: float = 0.0
var _head: float = -20.0
var _seed: float = 0.0
var _parts: Array = []
var _eye_trail: PackedVector2Array = PackedVector2Array()
var _last: Vector2 = Vector2.INF
var _speed: float = 0.0
var _move_dir: Vector2 = Vector2.ZERO
var _steam_acc: float = 0.0
var _kick_acc: float = 0.0


func _ready() -> void:
	top_level = true
	z_index = 1
	_seed = randf() * TAU


func restart(kind: String, duration: float) -> void:
	_kind = kind
	_dur = maxf(duration, 0.1)
	_t = 0.0
	_steam_acc = STEAM_EVERY * 0.6
	_kick_acc = 0.0
	_eye_trail = PackedVector2Array()
	var p: Node2D = get_parent() as Node2D
	_head = D.head_offset(p, -20.0)
	if p != null:
		global_position = p.global_position
		_last = p.global_position
	visible = true
	set_process(true)


func _process(delta: float) -> void:
	var p: Node2D = get_parent() as Node2D
	if p == null:
		return
	global_position = p.global_position
	_t += delta
	if _last != Vector2.INF:
		var step: Vector2 = global_position - _last
		var sp: float = step.length() / maxf(delta, 0.0001)
		_speed = lerpf(_speed, sp, clampf(delta * 14.0, 0.0, 1.0))
		if step.length() > 0.05:
			_move_dir = _move_dir.lerp(step.normalized(), clampf(delta * 16.0, 0.0, 1.0)).normalized()
	_last = global_position
	var active: bool = _t < _dur and p.get("is_dead") != true
	if active:
		if _kind == "cry":
			_steam_acc += delta
			if _steam_acc >= STEAM_EVERY:
				_steam_acc -= STEAM_EVERY
				var side: float = randf_range(-3.5, 3.5)
				_parts.append({"k": "steam", "p": global_position + Vector2(side, _head + 4.0), "v": Vector2(side * 2.0, -20.0),
					"t": 0.0, "life": 0.62, "r0": 1.1, "r1": 2.5})
		elif _kind == "sprint":
			_kick_acc += delta
			if _kick_acc >= KICK_EVERY and _speed > 40.0:
				_kick_acc = 0.0
				var back: Vector2 = -_move_dir if _move_dir != Vector2.ZERO else Vector2.DOWN
				_parts.append({"k": "kick", "p": global_position + back * 3.0, "v": back * randf_range(16.0, 30.0) + Vector2(0.0, -8.0),
					"t": 0.0, "life": 0.4, "r0": 1.4, "r1": 3.0})
			_eye_trail.insert(0, global_position + Vector2(0.0, _head + 4.0))
			if _eye_trail.size() > EYE_TRAIL:
				_eye_trail.resize(EYE_TRAIL)
	elif _eye_trail.size() > 0:
		_eye_trail.resize(_eye_trail.size() - 1)
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= float(q["life"]):
			_parts.remove_at(i)
			continue
		var v: Vector2 = q["v"]
		q["p"] = Vector2(q["p"]) + v * delta
		q["v"] = v * maxf(0.0, 1.0 - 2.5 * delta)
	if not active and _parts.is_empty() and _eye_trail.is_empty():
		visible = false
		set_process(false)
		return
	queue_redraw()


func _draw() -> void:
	var head := Vector2(0.0, _head)
	if _kind == "cry":
		_draw_cry(head)
	elif _kind == "sprint":
		_draw_sprint(head)


func _draw_cry(head: Vector2) -> void:
	if _t < 0.28:
		var u: float = _t / 0.28
		var fade: float = 1.0 - smoothstep(0.4, 1.0, u)
		for i in range(5):
			var a: float = deg_to_rad(-150.0 + 30.0 * float(i)) + sin(_seed + i) * 0.12
			var dir := Vector2.from_angle(a)
			var s: Vector2 = head + dir * lerpf(2.0, 5.0, u)
			var l: float = lerpf(4.0, 9.0, ease(u, 0.5)) * (1.0 if i % 2 == 0 else 0.7)
			D.tapered_line(self, s, s + dir * l, Color(RAGE_CORE, fade), Color(RAGE_RAY, 0.0), 1)
		D.disc(self, head, 2.2 * (1.0 - u), Color(RAGE_CORE, 0.9 * fade))
	var passes: Array = [2, 1, 0]
	for pass_i: int in passes:
		for q: Dictionary in _parts:
			if str(q["k"]) != "steam":
				continue
			var u: float = float(q["t"]) / float(q["life"])
			var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(u)) * (1.0 - smoothstep(0.65, 1.0, u) * 0.7)
			var a: float = 0.78 * (1.0 - smoothstep(0.45, 1.0, u))
			var c: Vector2 = Vector2(q["p"]) - global_position
			match pass_i:
				2:
					D.disc(self, c + Vector2(0.0, 0.6) * TEXEL, r, Color(STEAM[2], a))
				1:
					D.disc(self, c - Vector2(0.0, r * 0.2) * TEXEL, r * 0.84, Color(STEAM[1], a))
				0:
					if r >= 1.6:
						D.disc(self, c - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.42, Color(STEAM[0], a))


func _draw_sprint(head: Vector2) -> void:
	for q: Dictionary in _parts:
		if str(q["k"]) != "kick":
			continue
		var u: float = float(q["t"]) / float(q["life"])
		var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(u)) * (1.0 - smoothstep(0.6, 1.0, u) * 0.7)
		var a: float = 0.75 * (1.0 - smoothstep(0.4, 1.0, u))
		var c: Vector2 = Vector2(q["p"]) - global_position
		D.disc(self, c + Vector2(0.0, 0.5) * TEXEL, r, Color(KICK[2], a))
		D.disc(self, c - Vector2(0.0, r * 0.2) * TEXEL, r * 0.8, Color(KICK[1], a))
		if r >= 1.5:
			D.px(self, c - Vector2(r * 0.3, r * 0.5) * TEXEL, Color(KICK[0], a), 1)
	var active: bool = _t < _dur
	if active and _speed > 60.0 and _move_dir != Vector2.ZERO:
		var perp := Vector2(-_move_dir.y, _move_dir.x)
		var body := Vector2(0.0, _head * 0.45)
		var l: float = clampf(_speed * 0.07, 6.0, 20.0)
		var tail_fade: float = 1.0 - smoothstep(_dur - 0.25, _dur, _t)
		for s in [-4.0, 0.0, 4.0]:
			var ll: float = l * (1.0 if s == 0.0 else 0.7)
			var a: Vector2 = body - _move_dir * 6.0 + perp * s
			D.tapered_line(self, a, a - _move_dir * ll, Color(STREAK, 0.85 * tail_fade), Color(STREAK, 0.0), 1)
	for i in range(1, _eye_trail.size()):
		var u: float = float(i) / float(EYE_TRAIL)
		var ca: Vector2 = _eye_trail[i - 1] - global_position
		var cb: Vector2 = _eye_trail[i] - global_position
		D.line(self, ca, cb, Color(EYE, 0.95 * (1.0 - u)), 2 if u < 0.35 else 1)
		if u < 0.25:
			D.line(self, ca, cb, Color(EYE_CORE, 0.8 * (1.0 - u * 4.0)), 1)
	if _t < 0.22:
		var f: float = 1.0 - _t / 0.22
		var e: Vector2 = head + Vector2(0.0, 4.0)
		var arm: int = int(round(1.0 + 3.0 * f))
		for k in range(-arm, arm + 1):
			D.px(self, e + Vector2(k, 0) * TEXEL, Color(EYE, f), 1)
			D.px(self, e + Vector2(0, k) * TEXEL, Color(EYE, f), 1)
		D.px(self, e, Color(EYE_CORE, f), 1)
