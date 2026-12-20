extends Node

## KALE VADİSİ karanlık makyajı (2026-12-20, madde 1377): hikâye nesneleri (kale_sus.gd), lanet lekesi, üste ağaç yok, yollar açık.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const SusScript: GDScript = preload("res://scripts/kale_sus.gd")

var _harita: Node = null


func _scene() -> Node:
	_harita = (load(str(MapProfiles.get_profile(MapProfiles.KALE_ID)["sahne"])) as PackedScene).instantiate()
	_harita.name = "Harita"
	add_child(_harita)
	return _harita


func _clean() -> void:
	_harita.free()


func test_no_trees_inside_the_enemy_base() -> void:
	var h: Node = _scene()
	var floor_layer := h.get_node("Yer/Zemin Taş") as TileMapLayer
	for path: String in ["Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Ağaç 1", "Shader Eklenecek/Ağaç 2", "Shader Eklenecek/Animasyonsuz çalılar"]:
		for c: Vector2i in (h.get_node(path) as TileMapLayer).get_used_cells():
			assert(not (c.x > 199 and floor_layer.get_cell_source_id(c) != -1), "üsün içinde ağaç: %s %s" % [path, str(c)])
	_clean()


func test_pieces_have_art_and_stand_clear_of_spawn_and_objects() -> void:
	var spawn: Rect2 = Meta.YARATIK_USSU
	for q: Array in Meta.SUSLER:
		assert(q[3] >= SusScript.STATUE or Meta.SUS_PARCALAR.has(q[0]), "atlas parçası: %s" % q[0])
		if q[3] == SusScript.FLAT:
			continue
		var foot: Vector2 = Vector2((q[1] as Vector2).x + 8.0, float(q[2]) - 4.0)
		assert(not spawn.has_point(foot), "doğuş alanında nesne: %s" % q[0])
		for t: Vector2 in Meta.KULELER + Meta.BIZIM_KULELER:
			assert(t.distance_to(foot) > 24.0, "kulenin içinde: %s" % q[0])


func test_build_layers_flames_and_culling() -> void:
	var h: Node = _scene()
	var m: Node = SusScript.attach(self, h, MapProfiles.get_profile(MapProfiles.KALE_ID))
	assert(m != null, "kale haritasında kurulur")
	var ground: Node = h.get_node("Orman parçaları/KaleZeminSusu")
	assert(ground.get_index() == h.get_node("Orman parçaları/Orman parçaları 2").get_index() + 1, "leke çimenin üstünde, nesnelerin altında")
	assert(ground.has_node("LanetLekesi") and ground.has_node("TepeLekesi"), "zemin + tepe lekesi")
	assert((h.get_node("Orman parçaları/Dış orman tepe") as CanvasItem).z_index == SusScript.PLATEAU_Z, "tepe ağaçları tepenin üstünde")
	var pieces: Array = m.get("pieces")
	var flat: int = Meta.SUSLER.filter(func(q: Array) -> bool: return q[3] == SusScript.FLAT).size()
	assert(pieces.size() + flat == Meta.SUSLER.size(), "her nesne kuruldu: %d + %d" % [pieces.size(), flat])
	for p: Dictionary in pieces:
		var s: Sprite2D = p["node"]
		assert(s.get_parent() == self and s.is_in_group("ysort_props"), "yaratıklarla ayak sırasında")
		assert(absf(s.global_position.y + float(s.get_meta("_foot_local")) - float(p["base"])) < 0.01, "ayak çizgisi")
	var fires: Array = m.get("_fires")
	assert(fires.size() >= 10, "yeşil alevler: %d" % fires.size())
	for s: Sprite2D in fires:
		s.visible = true
	var f0: int = (fires[0] as Sprite2D).frame
	m.call("_process", SusScript.FRAME_SEC + 0.01)
	assert((fires[0] as Sprite2D).frame == (f0 + 1) % SusScript.FRAMES, "alev oynar")
	m.call("_cull")
	var shown: int = pieces.filter(func(p: Dictionary) -> bool: return (p["node"] as Sprite2D).visible).size()
	assert(shown < pieces.size(), "ekran dışındakiler gizlenir: %d" % shown)
	var one: Dictionary = {"x": 100.0, "base": 100.0, "top": 40.0, "half": 20.0}
	assert(SusScript.covered([Vector4(100, 80, 8, 0)] as Array[Vector4], one) and not SusScript.covered([Vector4(100, 110, 8, 0)] as Array[Vector4], one), "arkadaki örtülür, öndeki örtülmez")
	for p: Dictionary in pieces:
		(p["node"] as Node).free()
	m.free()
	_clean()


func test_other_maps_have_no_dark_props() -> void:
	for id: String in ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"]:
		assert(not MapProfiles.get_profile(id).has("susler"), "%s etkilenmez" % id)
	assert(SusScript.attach(self, self, {}) == null, "listesiz haritada kurulmaz")


## Lanetli yerde çim / toprak / ot da mora döner (2026-12-20): renk ayarı gölgelendiricisi alan dokusunu okur; başka haritada kapalı.
func test_cursed_ground_color_reaches_every_layer_and_resets() -> void:
	var Grade: GDScript = load("res://scripts/map_color_grade.gd")
	var prof: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	var field := load(str(prof["lanet_alani"])) as Texture2D
	var img: Image = field.get_image()
	var at := func(cell: Vector2) -> float: return img.get_pixelv(Vector2i(cell * 2.0)).r
	assert(at.call(Vector2(66, 78)) == 0.0, "ev yakası yeşil")
	assert(at.call(Vector2(186, 50)) > 0.95 and at.call(Vector2(236, 90)) > 0.95, "üssün çevresi ve sur dibi tam lanetli")
	assert(absf(at.call(Vector2(215, 80)) - 0.45) < 0.03, "avlu taşı yarı solgun")
	for y: int in [40, 60, 80, 104]:
		for x in range(140, 184):
			assert(absf(at.call(Vector2(x + 1, y)) - at.call(Vector2(x, y))) < 0.12, "geçiş yumuşak: %d,%d" % [x, y])
	var h: Node = _scene()
	Grade.call("attach", h)
	var front := (h.get_node("Kale/Kale") as TileMapLayer).duplicate() as TileMapLayer
	front.name = "Kale ön"
	front.material = (Grade.call("plain_material") as ShaderMaterial).duplicate()
	add_child(front)
	Grade.call("set_curse", h, field, field.get_size() * SusScript.FIELD_PX)
	for path: String in ["Yer/Zemin Çimen", "Yer/Zemin Toprak", "Yer/Zemin Taş", "Orman parçaları/Orman parçaları 2", "Orman parçaları/Dış orman 1", "Shader Eklenecek/Çalılar", "Shader Eklenecek/Ağaç 0"]:
		var v: Vector4 = ((h.get_node(path) as TileMapLayer).material as ShaderMaterial).get_shader_parameter("hr_lanet_ayar")
		assert(v.z == 1.0 and Vector2(v.x, v.y) == field.get_size() * SusScript.FIELD_PX, "%s laneti okur" % path)
		assert((v.w == 1.0) == (path in Grade.get("CURSE_DIRT_LAYERS")), "%s toprak payı" % path)
	for path: String in ["Kale/Kale duvar", "Kale/Kale", "Kale/Kale kule"]:
		assert((((h.get_node(path) as TileMapLayer).material as ShaderMaterial).get_shader_parameter("hr_lanet_ayar") as Vector4).w == 2.0, "%s taş tonu" % path)
	assert(((front.material as ShaderMaterial).get_shader_parameter("hr_lanet_ayar") as Vector4).w == 2.0, "yaratığın önüne çizilen kale kopyası da taş tonunda")
	front.free()
	Grade.call("attach", h)
	var off: Vector4 = (Grade.call("plain_material") as ShaderMaterial).get_shader_parameter("hr_lanet_ayar")
	assert(off.z == 0.0, "harita değişince lanet kapanır")
	_clean()
