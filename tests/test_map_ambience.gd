extends Node

const AmbientScript: GDScript = preload("res://scripts/wind_breeze_ambient.gd")


func _ambient(map_id: String) -> AudioStreamPlayer:
	var old_map: String = GameManager.selected_map
	GameManager.selected_map = map_id
	var a := AudioStreamPlayer.new()
	a.set_script(AmbientScript)
	add_child(a)
	GameManager.selected_map = old_map
	return a


func test_swamp_plays_its_own_loop() -> void:
	var a := _ambient("bataklik_ada")
	assert(a.stream is AudioStreamOggVorbis and (a.stream as AudioStreamOggVorbis).loop, "döngülü OGG: %s" % str(a.stream))
	assert(a.stream.resource_path.ends_with("bataklik_ambience_loop.ogg"), "parça: %s" % a.stream.resource_path)
	assert(a.bus == &"Ambient" and a.playing, "bus: %s çalıyor: %s" % [a.bus, a.playing])
	a.free()


func test_other_maps_keep_forest_wind() -> void:
	var a := _ambient("dort_kose")
	assert(a.stream.resource_path.ends_with("forest_ambient.mp3"), "parça: %s" % a.stream.resource_path)
	assert(is_equal_approx(a.volume_db, AmbientScript.DEFAULT_DB), "ses: %s" % a.volume_db)
	a.free()
