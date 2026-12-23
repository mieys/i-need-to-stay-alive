extends Sprite2D


const SHEETS: Array[Texture2D] = [preload("res://assets/kule/okcu_1.png"), preload("res://assets/kule/okcu_2.png")]
const CELL := 48
const CUT := 34
const ROW_SIDE := 0
const ROW_DOWN := 1
const ROW_UP := 2
const IDLE_MSEC := 220
const DRAW_SECONDS := 0.34
const POSES := [[0.10, 4], [0.20, 5], [DRAW_SECONDS, 6], [0.50, 7]]
const STEEP := 1.6
const MUZZLE := [Vector2(13.0, -11.0), Vector2(0.0, -6.0), Vector2(0.0, -32.0)]

var row: int = ROW_SIDE
var _t: float = -1.0
var _phase: int = 0


func setup(i: int) -> void:
	texture = SHEETS[i % SHEETS.size()]
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	offset = Vector2(-CELL * 0.5, -CUT)
	region_enabled = true
	flip_h = true
	_phase = i * 2
	_show(0)


func aim(dir: Vector2) -> void:
	row = ROW_SIDE
	if absf(dir.y) > absf(dir.x) * STEEP:
		row = ROW_DOWN if dir.y > 0.0 else ROW_UP
	flip_h = row == ROW_SIDE and dir.x > 0.0
	_t = 0.0
	_show(int(POSES[0][1]))


func muzzle() -> Vector2:
	var at: Vector2 = MUZZLE[row]
	if not flip_h:
		at.x = -at.x
	return global_position + at


func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		for p: Array in POSES:
			if _t < float(p[0]):
				_show(int(p[1]))
				return
		_t = -1.0
	@warning_ignore("integer_division")
	_show((Time.get_ticks_msec() / IDLE_MSEC + _phase) % 4)


func _show(col: int) -> void:
	region_rect = Rect2(col * CELL, row * CELL, CELL, CUT)
