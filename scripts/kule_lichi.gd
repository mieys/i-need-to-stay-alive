extends Sprite2D


const SHEETS: Array[Texture2D] = [
	preload("res://assets/kule/lich_1.png"), preload("res://assets/kule/lich_2.png"), preload("res://assets/kule/lich_3.png"),
]
const CELL := 64
const CUT := 42
const ROW_DOWN := 0
const ROW_UP := 1
const ROW_LEFT := 2
const ROW_RIGHT := 3
const STEEP := 1.6
const IDLE_COL := 8
const IDLE_MSEC := 200
const CAST_SECONDS := 0.5
const FLASH_COL := 5
const TAIL_SECONDS := 0.24
const TAIL_COLS := 3
const TIP: Array[Vector2] = [Vector2(9.5, -19.5), Vector2(-10.5, -19.5), Vector2(-18.5, -24.5), Vector2(18.5, -24.5)]

var row: int = ROW_LEFT
var _t: float = -1.0


func setup(i: int) -> void:
	texture = SHEETS[posmod(i, SHEETS.size())]
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	offset = Vector2(-CELL * 0.5, -CUT)
	region_enabled = true
	_show(IDLE_COL)


static func row_for(dir: Vector2) -> int:
	if absf(dir.y) > absf(dir.x) * STEEP:
		return ROW_DOWN if dir.y > 0.0 else ROW_UP
	return ROW_RIGHT if dir.x > 0.0 else ROW_LEFT


static func tip_for(dir: Vector2) -> Vector2:
	return TIP[row_for(dir)]


func cast(dir: Vector2) -> void:
	row = row_for(dir)
	_t = 0.0
	_show(0)


func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		if _t < CAST_SECONDS:
			_show(int(_t / CAST_SECONDS * float(FLASH_COL)))
			return
		var tail: float = (_t - CAST_SECONDS) / TAIL_SECONDS
		if tail < 1.0:
			_show(FLASH_COL + int(tail * float(TAIL_COLS)))
			return
		_t = -1.0
	@warning_ignore("integer_division")
	_show(IDLE_COL + (Time.get_ticks_msec() / IDLE_MSEC) % 4)


func _show(col: int) -> void:
	region_rect = Rect2(col * CELL, row * CELL, CELL, CUT)
