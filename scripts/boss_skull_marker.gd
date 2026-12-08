extends Node2D


const ArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const SMOOTH := 18.0

var y_offset: float = -80.0
var _y_smooth: float = -80.0
var _enemy: Node = null


func _ready() -> void:
	_enemy = get_parent()
	set_process(_enemy != null and _enemy.has_method("get_boss_marker_offset"))


func set_offset(offset: float) -> void:
	_y_smooth = offset
	y_offset = roundf(offset)
	queue_redraw()


func set_health(_current: float, _max_value: float) -> void:
	pass


func set_shield(_current: float, _max_value: float) -> void:
	pass


func _process(delta: float) -> void:
	if _enemy == null or not is_instance_valid(_enemy):
		return
	if _enemy.get("is_dead") == true:
		visible = false
		return
	var target: float = _enemy.call("get_boss_marker_offset")
	_y_smooth = lerpf(_y_smooth, target, 1.0 - exp(-SMOOTH * delta))
	var y: float = roundf(_y_smooth)
	if y != y_offset:
		y_offset = y
		queue_redraw()


@warning_ignore("integer_division")
func _draw() -> void:
	ArtScript.skull_plate(self, Vector2(-float(ArtScript.PLATE_SIZE) * 0.5, y_offset), 1.0)
