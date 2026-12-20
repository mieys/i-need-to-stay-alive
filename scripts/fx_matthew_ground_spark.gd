extends Node2D

const ML := preload("res://scripts/matthew_lightning.gd")
const COL_AMB := Color8(204, 136, 20)
const COL_YEL := Color8(250, 208, 52)
const COL_PALE := Color8(255, 240, 140)
const COL_CREAM := Color8(255, 255, 232)
const CRACK_SEC := 0.06
const FLASH_SEC := 0.08
const HOP_GRAVITY := 70.0
const ARC_SEC := 0.12
const ARC_REFLASH_AT := 0.2
const FLICKER_MIN := 0.75

var life: float = 0.4
var stream: AudioStream = null
var volume_db: float = 0.0
var pitch: float = 1.0
var big: bool = false
var arc_from: Vector2 = Vector2.ZERO
var z: int = 1

var _t: float = 0.0
var _crack: int = 0
var _crack_t: float = 0.0
var _seed: int = 0
var _branches: Array = []
var _hops: Array = []
var _flicker: float = 1.0
var _audio: AudioStreamPlayer2D = null
var _visual_done: bool = false
var _arc_src: Vector2i = Vector2i.ZERO


func _ready() -> void:
	z_index = z
	scale = Vector2(ML.WORLD_TEXEL, ML.WORLD_TEXEL)
	_seed = randi() % 100000
	_arc_src = Vector2i(((arc_from - global_position) / ML.WORLD_TEXEL).round())
	var n: int = randi_range(4, 5) if big else randi_range(3, 4)
	var base_a: float = randf() * TAU
	for i in n:
		var a: float = base_a + TAU * float(i) / float(n) + randf_range(-0.5, 0.5)
		var dir := Vector2(cos(a), sin(a) * 0.5).normalized()
		var length: int = randi_range(10, 16) if big else randi_range(7, 12)
		_branches.append([dir, length, randf() < 0.4])
	var hop_n: int = randi_range(4, 6) if big else randi_range(3, 4)
	for i in hop_n:
		var hv := Vector2(randf_range(-26.0, 26.0), -randf_range(30.0, 52.0))
		_hops.append([Vector2.ZERO, hv, randf_range(0.0, 0.12)])
	if stream != null:
		_audio = AudioStreamPlayer2D.new()
		_audio.stream = stream
		_audio.volume_db = volume_db
		_audio.pitch_scale = pitch
		_audio.max_distance = 1500.0
		add_child(_audio)
		_audio.finished.connect(_on_audio_done)
		_audio.play()


func _on_audio_done() -> void:
	_audio = null
	if _visual_done:
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		if not _visual_done:
			_visual_done = true
			queue_redraw()
		if _audio == null or not is_instance_valid(_audio) or not _audio.playing:
			queue_free()
		return
	_crack_t += delta
	if _crack_t >= CRACK_SEC:
		_crack_t = 0.0
		_crack += 1
		_flicker = randf_range(FLICKER_MIN, 1.0)
	for h: Array in _hops:
		var age: float = _t - float(h[2])
		if age <= 0.0:
			continue
		var v: Vector2 = h[1]
		v.y += HOP_GRAVITY * delta
		h[1] = v
		h[0] = Vector2(h[0]) + v * delta
	queue_redraw()


func _rnd(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


func _alpha() -> float:
	if _t < FLASH_SEC:
		return 1.0
	var u: float = _t / maxf(life, 0.01)
	var fade: float = 1.0 if u < 0.65 else 1.0 - (u - 0.65) / 0.35
	return clampf(fade * _flicker, 0.0, 1.0)


func _draw() -> void:
	if _visual_done:
		return
	var a: float = _alpha()
	if a <= 0.01:
		return
	if _arc_src != Vector2i.ZERO and (_t < ARC_SEC or (_t >= ARC_REFLASH_AT and _t < ARC_REFLASH_AT + ARC_SEC * 0.5)):
		_draw_arc(1.0 if _t < ARC_SEC else 0.7)
	for c: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		_px(c, COL_CREAM, a)
	for c: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(0, 1), Vector2i(0, -2)]:
		_px(c, COL_PALE, a * 0.8)
	for c: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(2, -1), Vector2i(-2, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		_px(c, COL_YEL, a * 0.35)
	var bi: int = 0
	for br: Array in _branches:
		bi += 1
		var dir: Vector2 = br[0]
		var length: int = br[1]
		var perp := Vector2(-dir.y, dir.x)
		var o: int = 0
		var seg_left: int = 2
		var prev := Vector2i.ZERO
		for d in range(1, length + 1):
			seg_left -= 1
			if seg_left <= 0:
				seg_left = 2 + int(_rnd(float(_seed + bi * 17 + d), float(_crack)) * 2.0)
				o = int(roundf((_rnd(float(_seed + bi * 31 + d), 50.0 + float(_crack)) - 0.5) * 3.0))
			var p := Vector2i((dir * float(d) + perp * float(o)).round())
			var f: float = float(d) / float(length)
			var col: Color = COL_CREAM if f < 0.25 else (COL_PALE if f < 0.5 else (COL_YEL if f < 0.8 else COL_AMB))
			var pa: float = a * (1.0 - 0.5 * f)
			if p != prev and absi(p.x - prev.x) + absi(p.y - prev.y) > 1:
				_px(Vector2i(prev.x, p.y), col, pa)
			_px(p, col, pa)
			if f < 0.4:
				_px(p + Vector2i(0, 1), COL_YEL, pa * 0.22)
				_px(p + Vector2i(0, -1), COL_YEL, pa * 0.22)
			if bool(br[2]) and d == length / 2 + 1:
				var fork := Vector2i((Vector2(p) + (dir + perp * (1.0 if _rnd(float(_seed + bi), float(_crack)) > 0.5 else -1.0)).normalized() * 2.0).round())
				_px(fork, COL_YEL, pa * 0.8)
				_px(fork + (fork - p), COL_AMB, pa * 0.6)
			prev = p
	for h: Array in _hops:
		if _t < float(h[2]):
			continue
		var hp: Vector2 = h[0]
		var hc := Vector2i(hp.round())
		_px(hc, COL_PALE, a)
		_px(hc + Vector2i(0, 1), COL_AMB, a * 0.5)


func _draw_arc(a: float) -> void:
	var span := Vector2(_arc_src)
	var steps: int = int(span.length())
	if steps < 4:
		return
	var perp := Vector2(-span.y, span.x).normalized()
	var o: int = 0
	var seg_left: int = 0
	var prev := _arc_src
	for i in range(steps + 1):
		seg_left -= 1
		if seg_left <= 0:
			seg_left = 2 + int(_rnd(float(_seed * 3 + i), 90.0 + float(_crack)) * 3.0)
			var amp: float = 2.0 if i > 2 and i < steps - 2 else 0.0
			o = int(roundf((_rnd(float(_seed * 7 + i), 70.0 + float(_crack)) - 0.5) * 2.0 * amp))
		var p := Vector2i((span * (1.0 - float(i) / float(steps)) + perp * float(o)).round())
		if absi(p.x - prev.x) + absi(p.y - prev.y) > 1:
			_px(Vector2i(prev.x, p.y), COL_PALE, a)
		_px(p, COL_CREAM, a)
		_px(p + Vector2i(1, 0), COL_YEL, a * 0.3)
		_px(p + Vector2i(-1, 0), COL_YEL, a * 0.3)
		prev = p


func _px(c: Vector2i, col: Color, a: float) -> void:
	draw_rect(Rect2(Vector2(c), Vector2.ONE), Color(col.r, col.g, col.b, a))
