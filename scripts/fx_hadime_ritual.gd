extends Node2D


const HadimeMath := preload("res://scripts/hadime_math.gd")
const BlotScript := preload("res://scripts/fx_hadime_blot.gd")
const MAGIC: Texture2D = preload("res://assets/fx/hadime/rituel/buyu.png")
const PIECES: Texture2D = preload("res://assets/fx/hadime/rituel/parca.png")
const MAGIC_CELL := 44
const DOT_CELL := 8
const DOT_OUTLINE_ROW := 4
const ROW_HALO := 0
const ROW_BACK := 1
const ROW_ORB := 2
const ROW_FRONT := 3
const FRAME_HALF := Vector2(24.0, 24.0)
const FEET_ART := Vector2(23.5, 39.0)
const RING := Vector2(25.0, 9.0)
const SPIN_FPS := 18.0
const ORB_STEPS := 8
const WISPS := 7
const WISP_STAGGER := 0.02
const WISP_TRAVEL := 0.27
const WISP_STEP := 0.02
const WISP_TURN := 3.0
const WISP_SIZES: Array[int] = [1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const WISP_ROWS: Array[int] = [3, 2, 2, 2, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0]
const FRONT_Z := 3
const ABORT_TIME := 0.12

const ORB_UP := {"down": Vector2(24.0, 4.0), "left": Vector2(22.0, 4.0), "right": Vector2(26.0, 4.0), "up": Vector2(24.0, 4.0)}
const ORB_MID := {"down": Vector2(24.0, 25.0), "left": Vector2(9.0, 20.0), "right": Vector2(38.0, 20.0), "up": Vector2(24.0, 17.0)}
const ORB_GROUND := {"down": Vector2(24.0, 41.0), "left": Vector2(12.0, 38.0), "right": Vector2(35.0, 38.0), "up": Vector2(24.0, 33.0)}

var face: String = "down"
var pit_pos: Vector2 = Vector2.ZERO
var size_mult: float = 1.0

var _t: float = 0.0
var _abort_t: float = -1.0
var _started_down: bool = false
var _front: Node2D = null


func _ready() -> void:
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_front = Node2D.new()
	_front.z_index = FRONT_Z
	_front.draw.connect(_draw_front)
	add_child(_front)
	_started_down = _host_down()


func _host_down() -> bool:
	var h: Node = get_parent()
	return h != null and (h.get("is_dead") == true or h.get("is_downed") == true)


func _host_anim() -> AnimatedSprite2D:
	var h: Node = get_parent()
	return h.get("anim") as AnimatedSprite2D if h != null else null


func orb_art(t: float) -> Vector2:
	var up: Vector2 = ORB_UP[face]
	if t <= HadimeMath.RITUAL_CHARGE:
		return up
	var u: float = clampf((t - HadimeMath.RITUAL_CHARGE) / (HadimeMath.RITUAL_TOUCH - HadimeMath.RITUAL_CHARGE), 0.0, 1.0)
	var mid: Vector2 = ORB_MID[face]
	var ground: Vector2 = ORB_GROUND[face]
	return up.lerp(mid, u).lerp(mid.lerp(ground, u), u)


func _art_to_global(art: Vector2) -> Vector2:
	var a: AnimatedSprite2D = _host_anim()
	return a.to_global(a.offset + art - FRAME_HALF) if a != null else global_position


func get_glow_segment() -> Array:
	var p: Vector2 = _art_to_global(orb_art(_t))
	return [p, p]


func get_night_glow_energy() -> float:
	if _abort_t >= 0.0:
		return clampf(1.0 - _abort_t / ABORT_TIME, 0.0, 1.0)
	return clampf(_t / 0.2, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if _abort_t >= 0.0:
		_abort_t += delta
		if _abort_t >= ABORT_TIME:
			queue_free()
			return
	elif _host_down() != _started_down:
		_abort_t = 0.0
	elif _t >= HadimeMath.RITUAL_TOUCH:
		_touch_ground()
		return
	queue_redraw()
	_front.queue_redraw()


func _touch_ground() -> void:
	var root: Node = get_tree().current_scene
	if root != null:
		var blot: Node2D = BlotScript.new()
		blot.from = _art_to_global(ORB_GROUND[face])
		blot.to = pit_pos
		blot.size_mult = size_mult
		blot.behind = face == "up"
		root.add_child(blot)
	queue_free()


func _begin(ci: CanvasItem) -> bool:
	var a: AnimatedSprite2D = _host_anim()
	if a == null:
		return false
	ci.draw_set_transform(a.position + (a.offset - FRAME_HALF) * a.scale, 0.0, a.scale)
	return true


func _cell(ci: CanvasItem, tex: Texture2D, cell: int, col: int, row: int, center: Vector2) -> void:
	var p: Vector2 = (center - Vector2.ONE * (cell * 0.5)).round()
	ci.draw_texture_rect_region(tex, Rect2(p, Vector2(cell, cell)), Rect2(col * cell, row * cell, cell, cell))


func _orb_behind() -> bool:
	return face == "up" and _t > HadimeMath.RITUAL_CHARGE


func _draw() -> void:
	if not _begin(self):
		return
	_draw_wisps(self, false)
	if _orb_behind():
		_draw_orb(self)


func _draw_front() -> void:
	if not _begin(_front):
		return
	if not _orb_behind():
		_draw_orb(_front)
	_draw_wisps(_front, true)


func _draw_orb(ci: CanvasItem) -> void:
	var grow: float = clampf((_t - 0.05) / (HadimeMath.RITUAL_CHARGE - 0.1), 0.0, 1.0)
	if _abort_t >= 0.0:
		grow *= clampf(1.0 - _abort_t / ABORT_TIME, 0.0, 1.0)
	if grow <= 0.0:
		return
	var c: Vector2 = orb_art(_t)
	var spin: int = int(_t * SPIN_FPS) % 8
	if grow > 0.25:
		_cell(ci, MAGIC, MAGIC_CELL, spin, ROW_HALO, c)
		_cell(ci, MAGIC, MAGIC_CELL, spin, ROW_BACK, c)
	_cell(ci, MAGIC, MAGIC_CELL, mini(int(grow * ORB_STEPS), ORB_STEPS - 1), ROW_ORB, c)
	if grow > 0.25:
		_cell(ci, MAGIC, MAGIC_CELL, spin, ROW_FRONT, c)


func _wisp_point(i: int, x: float) -> Array:
	var ang: float = TAU * float(i) * 0.382 + x * WISP_TURN
	var rad: float = 1.0 - 0.86 * pow(x, 1.3)
	var s: float = sin(ang)
	var y: float = lerpf(FEET_ART.y + s * RING.y * rad, ORB_UP[face].y, pow(x, 1.5))
	return [Vector2(FEET_ART.x + cos(ang) * RING.x * rad, y), s >= 0.0]


func _draw_wisps(ci: CanvasItem, front: bool) -> void:
	if _abort_t >= 0.0:
		return
	for outline: bool in [true, false]:
		for i in WISPS:
			var head: float = (_t - WISP_STAGGER * float(i)) / WISP_TRAVEL
			for k in range(WISP_SIZES.size() - 1, -1, -1):
				var x: float = head - WISP_STEP * float(k)
				if x <= 0.0 or x >= 1.0:
					continue
				var w: Array = _wisp_point(i, x)
				if bool(w[1]) == front:
					_cell(ci, PIECES, DOT_CELL, WISP_SIZES[k], DOT_OUTLINE_ROW if outline else WISP_ROWS[k], w[0])
