extends Node2D


const Z_GOK := -50
const Z_BULUT := 31
const GOK_TASMA := 2400.0
const SHADER := preload("res://scenes/gok_arka.gdshader")


static func dikissiz_suzulme(hiz: Vector2, doku: Vector2) -> Vector2:
	var t: float = float(ProjectSettings.get_setting("rendering/limits/time/time_rollover_secs", 3600.0))
	return Vector2(roundf(hiz.x * t / doku.x) * doku.x / t, roundf(hiz.y * t / doku.y) * doku.y / t)


func setup(profile: Dictionary) -> void:
	set_process(false)
	var cfg: Dictionary = profile.get("gok_arka", {})
	var tpath: String = str(cfg.get("doku", ""))
	if tpath != "" and ResourceLoader.exists(tpath):
		var alan: Rect2i = profile.get("oyun_alani", Rect2i(0, 0, 200, 200))
		var r := Rect2(Vector2(alan.position) * 16.0, Vector2(alan.size) * 16.0).grow(GOK_TASMA)
		var s := Sprite2D.new()
		s.name = "Gok"
		s.texture = load(tpath) as Texture2D
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(Vector2.ZERO, r.size)
		s.position = r.position
		s.z_index = Z_GOK
		s.z_as_relative = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var hiz: Vector2 = cfg.get("suzulme", Vector2.ZERO)
		if hiz != Vector2.ZERO and s.texture != null:
			var gm := ShaderMaterial.new()
			gm.shader = SHADER
			gm.set_shader_parameter("suzulme", dikissiz_suzulme(hiz, s.texture.get_size()))
			s.material = gm
		add_child(s)
	var bpath: String = str(cfg.get("bulut", ""))
	var meta: Variant = profile.get("meta", null)
	if bpath == "" or not ResourceLoader.exists(bpath) or not (meta is Script):
		return
	var btex := load(bpath) as Texture2D
	var bm: ShaderMaterial = null
	if float(cfg.get("salinim", 0.0)) > 0.0:
		bm = ShaderMaterial.new()
		bm.shader = SHADER
		bm.set_shader_parameter("salinim", float(cfg.get("salinim", 0.0)))
	for e: Array in (meta as Script).get_script_constant_map().get("ETEK_BULUT", []):
		var sp := Sprite2D.new()
		sp.texture = btex
		sp.region_enabled = true
		sp.region_rect = e[0]
		sp.centered = false
		sp.position = e[1]
		sp.z_index = Z_BULUT
		sp.z_as_relative = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.material = bm
		add_child(sp)
