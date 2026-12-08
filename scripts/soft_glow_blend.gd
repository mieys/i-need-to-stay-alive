extends RefCounted


const SHADER: Shader = preload("res://shaders/yumusak_parilti.gdshader")

static var _mat: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat
