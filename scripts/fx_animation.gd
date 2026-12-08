extends AnimatedSprite2D


func _ready() -> void:
	animation_finished.connect(_on_animation_finished)
	var s: AudioStreamPlayer2D = get_node_or_null("Sound")
	if s:
		s.pitch_scale = randf_range(0.94, 1.06)
		s.play()
	play("play")
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(self):
			queue_free()
	)


func _on_animation_finished() -> void:
	_release_flash_glow()
	var s: AudioStreamPlayer2D = get_node_or_null("Sound")
	if s and is_instance_valid(s) and s.playing:
		visible = false
		await s.finished
	if is_instance_valid(self):
		queue_free()


func _release_flash_glow() -> void:
	var glow: Node2D = get_node_or_null("NightGlow") as Node2D
	if glow == null or float(glow.get("decay")) <= 0.0:
		return
	var parent: Node = get_parent()
	if parent == null:
		return
	glow.reparent(parent)
