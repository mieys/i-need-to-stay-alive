extends RefCounted


const SHADER: Shader = preload("res://shaders/menu_bg_blur.gdshader")


static func add_to(parent: Control) -> Control:
	var holder := Control.new()
	holder.name = "BgBlur"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	holder.add_child(copy)
	var rect := ColorRect.new()
	rect.name = "Blur"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	holder.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return holder
