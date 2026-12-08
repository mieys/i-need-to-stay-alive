extends RefCounted

const SHADER := preload("res://shaders/ev_dis_renk.gdshader")
const LAYERS: Array[String] = ["ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1"]


static func apply(harita: Node, ayar: Dictionary) -> int:
	if ayar.is_empty() or harita == null:
		return 0
	var layers: Dictionary = {}
	for path: String in LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		set_params(mat, ayar)
		layer.material = mat
		layer.use_parent_material = false
		layers[layer] = true
	if layers.is_empty() or not harita.is_inside_tree():
		return layers.size()
	for occ: Node in harita.get_tree().get_nodes_in_group("depth_occluders"):
		for f: Dictionary in occ.get("fronts"):
			if layers.has(f.get("layer")):
				var front := f.get("front") as TileMapLayer
				if front != null and front.material is ShaderMaterial:
					set_params(front.material, ayar)
	return layers.size()


static func set_params(mat: ShaderMaterial, a: Dictionary) -> void:
	mat.set_shader_parameter("evr_acik", 1.0)
	mat.set_shader_parameter("evr_doy", float(a.get("doy", 1.0)))
	mat.set_shader_parameter("evr_kontrast", float(a.get("kontrast", 1.0)))
	mat.set_shader_parameter("evr_parlak", float(a.get("parlak", 1.0)))
	mat.set_shader_parameter("evr_ortam", a.get("ortam", Vector4(0.5, 0.5, 0.5, 0.0)))
	mat.set_shader_parameter("evr_golge", a.get("golge", Vector4.ZERO))
	mat.set_shader_parameter("evr_isik", a.get("isik", Vector4(1.0, 1.0, 1.0, 0.0)))
	var bant := PackedVector4Array()
	var hedef := PackedVector4Array()
	for b: Array in a.get("bantlar", []):
		bant.append(Vector4(b[0], b[1], b[2], b[3]))
		hedef.append(Vector4(b[4], b[5], b[6], 0.0))
	while bant.size() < 3:
		bant.append(Vector4.ZERO)
		hedef.append(Vector4(-1.0, 0.0, 1.0, 0.0))
	mat.set_shader_parameter("evr_bant", bant)
	mat.set_shader_parameter("evr_bant_hedef", hedef)
	var rampa: Array = a.get("rampa", [])
	var r := PackedVector4Array()
	for v: Vector4 in rampa:
		r.append(v)
	while r.size() < 5:
		r.append(r[r.size() - 1] if r.size() > 0 else Vector4.ZERO)
	mat.set_shader_parameter("evr_rampa", r)
	mat.set_shader_parameter("evr_rampa_bant", a.get("rampa_bant", Vector4(0.33, 0.14, 0.0, 0.0)))
	mat.set_shader_parameter("evr_rampa_l", a.get("rampa_l", Vector4(0.333, 0.347, 1.0, 0.0)))
