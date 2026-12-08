extends Node

const MusicScript: GDScript = preload("res://scripts/map_music.gd")


class FakeBoss extends Node2D:
	var is_dead: bool = false


var _made: Array[Node] = []
var _old_map: String = ""


func _music(map_id: String) -> AudioStreamPlayer:
	_old_map = GameManager.selected_map
	GameManager.selected_map = map_id
	var m := AudioStreamPlayer.new()
	m.set_script(MusicScript)
	add_child(m)
	_made.append(m)
	return m


func _cleanup() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.selected_map = _old_map


func test_col_ada_loops_ibn_al_noor_on_music_bus() -> void:
	var m := _music("col_ada")
	assert(m.stream is AudioStreamMP3 and (m.stream as AudioStreamMP3).loop, "döngülü MP3: %s" % str(m.stream))
	assert(m.stream.resource_path.ends_with("map_music_ibn_al_noor.mp3"), "parça: %s" % m.stream.resource_path)
	assert(m.bus == &"Music", "bus: %s" % str(m.bus))
	m._process(0.3)
	assert(m.playing, "mini çölde çalmalı")
	_cleanup()


func test_other_maps_stay_silent() -> void:
	var m := _music("dort_kose")
	assert(m.stream == null and not m.playing and not m.is_processing(), "başka haritada müzik olmamalı")
	_cleanup()


func test_boss_pauses_and_death_resumes() -> void:
	var m := _music("col_ada")
	for i in range(10):
		m._process(0.3)
	var b := FakeBoss.new()
	b.add_to_group("boss")
	add_child(b)
	_made.append(b)
	for i in range(10):
		m._process(0.3)
	assert(m.stream_paused, "boss gelince harita müziği duraklamalı")
	b.is_dead = true
	for i in range(10):
		m._process(0.3)
	assert(not m.stream_paused and m.playing, "boss ölünce devam etmeli")
	assert(m.volume_db >= MusicScript.PLAY_DB - 0.01, "tam ses: %s" % m.volume_db)
	_cleanup()
