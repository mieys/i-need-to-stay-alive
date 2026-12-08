extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const LIFE := 0.28
const MAX_ALIVE := 16
const RING_DIRS: Array[Vector2] = [
	Vector2(1, 0), Vector2(0.7071, 0.7071), Vector2(0, 1), Vector2(-0.7071, 0.7071),
	Vector2(-1, 0), Vector2(-0.7071, -0.7071), Vector2(0, -1), Vector2(0.7071, -0.7071),
]
const SPARK_DIRS: Array[Vector2] = [
	Vector2(0.924, 0.383), Vector2(-0.383, 0.924), Vector2(-0.924, -0.383),
	Vector2(0.383, -0.924), Vector2(-0.924, 0.383), Vector2(0.924, -0.383),
]

static var _alive: int = 0

var color: Color = Color(1.0, 0.55, 0.15, 1.0)
var _t: float = 0.0
var _counted: bool = false


func _ready() -> void:
	if _alive >= MAX_ALIVE:
		queue_free()
		return
	_alive += 1
	_counted = true
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _exit_tree() -> void:
	if _counted:
		_alive -= 1
		_counted = false


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p: float = clampf(_t / LIFE, 0.0, 1.0)
	var ease_out: float = 1.0 - (1.0 - p) * (1.0 - p)
	var fade: float = 1.0 - p
	var hot: Color = color.lightened(0.45)
	if p < 0.35:
		PixelDraw.px(self, Vector2.ZERO, 3, Color(hot.r, hot.g, hot.b, 0.9 * (1.0 - p / 0.35)))
	var ring_r: float = 4.0 + 14.0 * ease_out
	var ring_col := Color(color.r, color.g, color.b, fade * 0.9)
	for d in RING_DIRS:
		PixelDraw.px(self, d * ring_r, 1, ring_col)
	var spark_col := Color(hot.r, hot.g, hot.b, fade)
	for i in range(SPARK_DIRS.size()):
		PixelDraw.px(self, SPARK_DIRS[i] * (5.0 + (16.0 + float(i % 3) * 4.0) * ease_out), 1, spark_col)
