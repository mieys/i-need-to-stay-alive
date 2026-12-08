extends ColorRect

func _process(_delta):
	var canvas_transform = get_viewport().canvas_transform
	var cam_scale = canvas_transform.get_scale()

	var world_offset = -canvas_transform.origin / cam_scale

	material.set_shader_parameter("camera_pos", world_offset)
	material.set_shader_parameter("camera_scale", cam_scale)
