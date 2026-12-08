extends Node2D


const LIFETIME := 0.35
const LINE_COLOR := Color(0.55, 1.0, 0.6, 0.9)

var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0


func setup(p_start: Vector2, p_end: Vector2) -> void:
	global_position = p_start
	start_pos = p_start
	end_pos = p_end


func _ready() -> void:
	z_index = 6


func get_glow_segment() -> Array:
	return [start_pos, end_pos]


func get_night_glow_energy() -> float:
	return 1.0 - clampf(_elapsed / LIFETIME, 0.0, 1.0)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= LIFETIME:
		queue_free()


func _draw() -> void:
	var t: float = clamp(_elapsed / LIFETIME, 0.0, 1.0)
	var alpha: float = 1.0 - t
	var local_end: Vector2 = end_pos - start_pos
	draw_line(Vector2.ZERO, local_end, Color(LINE_COLOR.r, LINE_COLOR.g, LINE_COLOR.b, LINE_COLOR.a * alpha), 1.5, true)
	draw_line(Vector2.ZERO, local_end, Color(1.0, 1.0, 1.0, 0.3 * alpha), 3.5, true)
	draw_circle(Vector2.ZERO, 3.0 * (1.0 - t), Color(0.7, 1.0, 0.75, alpha))
	draw_circle(local_end, 3.0 * (1.0 - t), Color(0.7, 1.0, 0.75, alpha))
