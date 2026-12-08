extends AnimatedSprite2D
class_name StunStarsFx


var _active_duration: float = 0.0
var _active_timer: float = 0.0
var _parent_body: Node2D = null


func _ready() -> void:
	_parent_body = get_parent() as Node2D
	_update_position()
	play("loop")


func setup(duration: float) -> void:
	_active_duration = duration
	_active_timer = duration


func _process(delta: float) -> void:
	_active_timer -= delta
	if _active_timer <= 0.0:
		queue_free()
		return
	_update_position()


func _update_position() -> void:
	if is_instance_valid(_parent_body) and _parent_body.has_method("get_overhead_bar_offset"):
		position = Vector2(0, _parent_body.get_overhead_bar_offset() + 14.0)
