extends Node2D


const FRAME := 0.08
const FRAMES := 3
const LASER: Array[Color] = [Color8(255, 128, 110), Color8(236, 58, 52), Color8(176, 28, 40)]
const TIP := Color8(255, 226, 212)
const WIDTH := 2.0

var source: Node2D = null
var _target: Node2D = null
var _dest: Vector2 = Vector2.ZERO
var _on_hit: Callable = Callable()
var _hit_done: bool = false
var _t: float = 0.0
var _end: Vector2 = Vector2.ZERO
var _frame: int = 0
var _key: Array = []


func _ready() -> void:
	top_level = true
	z_index = 60


func launch(from: Vector2, target: Node2D, dest: Vector2, px: float, on_hit: Callable) -> void:
	_target = target
	_dest = dest
	_on_hit = on_hit
	global_position = from
	scale = Vector2(px, px)
	_update_end()


func _process(delta: float) -> void:
	if not _hit_done:
		_hit_done = true
		if _on_hit.is_valid():
			_on_hit.call(_target if is_instance_valid(_target) else null)
	else:
		_t += delta
	_frame = int(_t / FRAME)
	if _frame >= FRAMES:
		queue_free()
		return
	if is_instance_valid(source) and source.has_method("muzzle"):
		global_position = source.muzzle()
	if is_instance_valid(_target) and _target.get("is_dead") != true:
		_dest = _target.global_position
	_update_end()
	var key: Array = [_end, _frame]
	if key != _key:
		_key = key
		queue_redraw()


func _update_end() -> void:
	_end = ((_dest - global_position) / maxf(0.001, absf(scale.x))).round()


func _px(p: Vector2, col: Color, size: float = WIDTH) -> void:
	draw_rect(Rect2(p.x - 0.5, p.y - 0.5, size, size), col)


func runs() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var n: int = int(maxf(absf(_end.x), absf(_end.y)))
	var x_major: bool = absf(_end.x) >= absf(_end.y)
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = a
	for i in range(1, n + 2):
		var p: Vector2 = (_end * (float(i) / float(n))).round() if i <= n else Vector2(INF, INF)
		if i <= n and ((p.y == a.y) if x_major else (p.x == a.x)):
			b = p
			continue
		if x_major:
			out.append(Rect2(minf(a.x, b.x) - 0.5, a.y - 0.5, absf(b.x - a.x) + 1.0, WIDTH))
		else:
			out.append(Rect2(a.x - 0.5, minf(a.y, b.y) - 0.5, WIDTH, absf(b.y - a.y) + 1.0))
		a = p
		b = p
	return out


func _draw() -> void:
	if _frame < 0 or _frame >= FRAMES:
		return
	var n: int = int(maxf(absf(_end.x), absf(_end.y)))
	if _frame == 2:
		for i in range(0, n + 1, 3):
			_px((_end * (float(i) / maxf(1.0, float(n)))).round(), LASER[2])
		return
	for r: Rect2 in runs():
		draw_rect(r, LASER[_frame])
	_tip(_end, LASER[_frame])
	if _frame == 0:
		_px(Vector2.ZERO, TIP)


func _tip(c: Vector2, rim: Color) -> void:
	draw_rect(Rect2(c.x + 1.5, c.y - 0.5, 1.0, 2.0), rim)
	draw_rect(Rect2(c.x - 1.5, c.y - 0.5, 1.0, 2.0), rim)
	draw_rect(Rect2(c.x - 0.5, c.y + 1.5, 2.0, 1.0), rim)
	draw_rect(Rect2(c.x - 0.5, c.y - 1.5, 2.0, 1.0), rim)
	_px(c, TIP)

