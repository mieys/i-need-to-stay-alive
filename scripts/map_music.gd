extends AudioStreamPlayer

const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const LowHpMusicScript := preload("res://scripts/low_hp_music.gd")
const PLAY_DB := -12.0
const SILENT_DB := -60.0
const FADE_IN_SEC := 2.0
const FADE_OUT_SEC := 1.5
const CHECK_INTERVAL := 0.25

var _check_left: float = 0.0
var _boss_alive: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	volume_db = SILENT_DB
	bus = preload("res://scripts/audio_buses.gd").music_bus()
	var path: String = str(MapProfilesScript.current().get("muzik", ""))
	if path != "":
		var mp3: AudioStreamMP3 = load(path) as AudioStreamMP3
		if mp3:
			mp3.loop = true
			stream = mp3
	set_process(stream != null)


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_boss_alive = _any_boss_alive()
	if _boss_alive or LowHpMusicScript.is_active_in(get_tree()):
		if playing and not stream_paused:
			volume_db = move_toward(volume_db, SILENT_DB, (PLAY_DB - SILENT_DB) / FADE_OUT_SEC * delta)
			if volume_db <= SILENT_DB:
				stream_paused = true
		return
	if stream_paused:
		stream_paused = false
	elif not playing:
		play(0.0)
	volume_db = move_toward(volume_db, PLAY_DB, (PLAY_DB - SILENT_DB) / FADE_IN_SEC * delta)


func _any_boss_alive() -> bool:
	for b in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get("is_dead") != true:
			return true
	return false
