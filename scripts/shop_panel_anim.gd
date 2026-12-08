extends Node

@onready var panel: Control = get_parent()
@onready var frame: Control = panel.get_node("Frame")

var _closing := false

func open_shop() -> void:
	_closing = false
	panel.visible = true
	var vp_size: Vector2 = panel.get_viewport_rect().size
	panel.global_position = (vp_size - panel.size) * 0.5
	frame.pivot_offset = frame.size / 2.0
	frame.scale = Vector2(0.82, 0.82)
	frame.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(frame, "scale", Vector2.ONE, 0.26)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "modulate:a", 1.0, 0.16)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func close_shop() -> void:
	if _closing:
		return
	_closing = true
	frame.pivot_offset = frame.size / 2.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(frame, "scale", Vector2(0.85, 0.85), 0.16)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(frame, "modulate:a", 0.0, 0.16)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		panel.visible = false
		_closing = false
		frame.scale = Vector2.ONE
		frame.modulate.a = 1.0
	)
