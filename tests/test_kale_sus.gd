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
	assert(not ground.has_node("LanetLekesi") and not ground.has_node("TepeLekesi"), "mor leke yok")
	assert((h.get_node("Orman parçaları/Dış orman tepe") as CanvasItem).z_index == SusScript.PLATEAU_Z, "tepe ağaçları tepenin üstünde")
	var pieces: Array = m.get("pieces")
	var flat: int = Meta.SUSLER.filter(func(q: Array) -> bool: return q[3] == SusScript.FLAT).size()
	assert(pieces.size() + flat == Meta.SUSLER.size(), "her nesne kuruldu: %d + %d" % [pieces.size(), flat])
	for p: Dictionary in pieces:
		var s: Sprite2D = p["node"]
		assert(s.get_parent() == self and s.is_in_group("ysort_props"), "yaratıklarla ayak sırasında")
		assert(absf(s.global_position.y + float(s.get_meta("_foot_local")) - float(p["base"])) < 0.01, "ayak çizgisi")
	var fires: Array = m.get("_fires")
	assert(fires.size() >= 2, "heykel alevleri: %d" % fires.size())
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


## Kullanıcı 2026-12-23: "sağ tarafın mor olmasını kaldır, sağ taraf da aynı renkte gözüksün".
func test_east_side_has_no_curse_color() -> void:
	var prof: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	for key: String in ["lanet_alani", "zemin_lekesi", "tepe_lekesi"]:
		assert(not prof.has(key), "lanet boyası kapalı: %s" % key)
	var h: Node = _scene()
	for layer: Node in h.find_children("*", "TileMapLayer", true, false):
		var ts: TileSet = (layer as TileMapLayer).tile_set
		if ts == null:
			continue
		for i in range(ts.get_source_count()):
			var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
			assert(src == null or src.texture == null or not src.texture.resource_path.contains("Lanetli"), "mor ağaç karosu: %s" % layer.name)
	_clean()
