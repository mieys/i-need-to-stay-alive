extends Node

## HARİTA SEÇİMİ 1. adım (madde 444): profil kaydı, seçim önceliği, Main'deki harita değişimi. Varsayılan harita ada.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const ALT := "col_ada"


func _set_map(id: String) -> void:
	GameManager.selected_map = id


func _fake_main() -> Node:
	var main := Node2D.new()
	main.name = "TestMain"
	for nm: String in ["Once", "Harita", "Sonra"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	return main


func test_default_is_island() -> void:
	if OS.get_environment("HARITA") != "":
		return ## ortam değişkeni ezer (geliştirme), bu testi koşturan ortamda olmamalı
	assert(MapProfiles.DEFAULT_ID == "dort_kose")
	assert(not MapProfiles.is_selectable("ana"), "eski ana harita oyunda yok")
	_set_map("ana")
	MapProfiles.apply_forced_map()
	assert(GameManager.selected_map == "dort_kose", "eski kayıt adaya düşer")
	for gone: String in ["bataklik", "col", "kis", "kadim_derinlikler", "batik_nekropol"]:
		assert(not MapProfiles.has_profile(gone), "silinen harita: " + gone)


func test_invalid_selection_falls_back_to_main() -> void:
	_set_map("yok_boyle_harita")
	if OS.get_environment("HARITA") == "":
		assert(MapProfiles.current_id() == MapProfiles.DEFAULT_ID)
	_set_map("ana")


func test_alternative_profile_flags_and_files() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map(ALT)
	assert(MapProfiles.current_id() == ALT)
	assert(not MapProfiles.feature("tanimsiz_bayrak")) ## tanımsız bayrak oyundaki haritalarda kapalı
	var paths: Array = MapProfiles.preload_paths()
	assert(paths.size() == 1 and ResourceLoader.exists(paths[0]))
	assert(MapProfiles.selectable_ids() == ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"])
	assert(MapProfiles.fallback_id() == "dort_kose")
	_set_map("ana")


func test_install_swaps_map_in_place() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map(ALT)
	var main: Node = _fake_main()
	assert(MapProfiles.install(main))
	var h: Node = main.get_node("Harita")
	assert(h.get_index() == 1) ## çizim sırası korunur
	assert(h.scene_file_path == str(MapProfiles.get_profile(ALT)["sahne"]))
	assert(main.get_child_count() == 3)
	assert(h.find_children("*", "TileMapLayer", true, false).size() >= 8)
	main.free()
	_set_map("ana")


## madde 823 -> 832: ada harita gölgesi kullanıcı isteğiyle KAPALI (profil "harita_golgesi" yorumda); genel bayrak (madde 484) kapalı, ana harita gölgesiz.
## Doku dosyası duruyor + attach() yolu çalışıyor (geri açılırsa diye).
func test_island_map_shadow_on_main_map_off() -> void:
	const MapShadows := preload("res://scripts/map_shadows.gd")
	const Flag := preload("res://scripts/shadows_flag.gd")
	assert(String(MapProfiles.get_profile("dort_kose").get("harita_golgesi", "")) == "")
	var tex: String = "res://assets/map/dort_kose_golgeleri.png"
	assert(ResourceLoader.exists(tex))
	assert(String(MapProfiles.get_profile("ana").get("harita_golgesi", "")) == "")
	assert(not Flag.map)
	var h1 := Node2D.new()
	for nm: String in ["Yer", "Su", "Orman parçaları"]:
		var n := Node2D.new()
		n.name = nm
		h1.add_child(n)
	var spr: Sprite2D = MapShadows.attach(h1, tex)
	assert(spr != null and spr.get_parent() == h1 and spr.get_index() == 2) ## zemin + suyun hemen üstü, objelerin altı
	assert(spr.texture != null and spr.texture.get_width() == 4096)
	h1.free()
	var h2 := Node2D.new()
	assert(MapShadows.attach(h2, "") == null) ## ana harita: bayrak kapalı -> düğüm yok
	h2.free()
