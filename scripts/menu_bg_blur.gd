extends RefCounted


const SHADER: Shader = preload("res://shaders/menu_bg_blur.gdshader")
const MENU_LOD := 2.6
const GAME_LOD := 3.0


static func add_to(parent: Node, lod: float = MENU_LOD) -> Control:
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
	mat.set_shader_parameter("blur_lod", lod)
	rect.material = mat
	holder.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return holder


static func add_under_hud(screen: Node, lod: float = GAME_LOD) -> void:
	var scene: Node = screen.get_tree().current_scene
	var hud: Node = scene.get_node_or_null("HUD") if scene else null
	if hud == null:
		add_to(screen, lod)
		return
	var under := CanvasLayer.new()
	under.name = "BgBlurLayer"
	under.layer = (hud as CanvasLayer).layer
	under.process_mode = Node.PROCESS_MODE_ALWAYS
	add_to(under, lod)
	scene.add_child(under)
	scene.move_child(under, hud.get_index())
	screen.tree_exiting.connect(under.queue_free)
