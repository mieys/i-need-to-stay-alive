extends AnimatedSprite2D


const SAFETY_LIFETIME := 4.0

@export var on_ground: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animation_finished.connect(queue_free)
	play(animation)
	if on_ground:
		_sink_to_ground.call_deferred()


func _sink_to_ground() -> void:
	if not is_inside_tree():
		return
	var root: Node = get_tree().current_scene
	if root == null or get_parent() != root:
		return
	var harita: Node = root.get_node_or_null("Harita")
	if harita != null:
		root.move_child(self, harita.get_index() + 1)
	get_tree().create_timer(SAFETY_LIFETIME, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())
