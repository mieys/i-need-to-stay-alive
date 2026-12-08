extends AudioStreamPlayer

const MUSIC_PATH := "res://assets/audio/menu_music_for_originz.mp3"
const PLAY_DB := -10.0
const SILENT_DB := -60.0
const FADE_IN_SEC := 0.15
const FADE_OUT_SEC := 1.2
const CHECK_INTERVAL := 0.0
const MAIN_TRACK := MUSIC_PATH
const MENU_SCENES: Dictionary = {
	"res://scenes/main_menu.tscn": MAIN_TRACK,
	"res://scenes/room_browser.tscn": MAIN_TRACK,
	"res://scenes/room_lobby.tscn": MAIN_TRACK,
}

var _check_left: float = 0.0
var _want: bool = false
var _want_track: String = ""
var _track: String = MUSIC_PATH
var _streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stream = _stream_for(MUSIC_PATH)
	volume_db = SILENT_DB
	bus = preload("res://scripts/audio_buses.gd").music_bus()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var scene: Node = get_tree().current_scene
		_want_track = str(MENU_SCENES.get(scene.scene_file_path, "")) if scene != null else ""
		_want = _want_track != ""
	if _want and playing and _want_track != _track:
		volume_db = move_toward(volume_db, SILENT_DB, (PLAY_DB - SILENT_DB) / FADE_OUT_SEC * delta)
		if volume_db <= SILENT_DB:
			stop()
	elif _want:
		if not playing and _want_track != _track:
			_track = _want_track
			stream = _stream_for(_track)
		if not playing and stream:
			play(0.0)
		volume_db = move_toward(volume_db, PLAY_DB, (PLAY_DB - SILENT_DB) / FADE_IN_SEC * delta)
	elif playing:
		volume_db = move_toward(volume_db, SILENT_DB, (PLAY_DB - SILENT_DB) / FADE_OUT_SEC * delta)
		if volume_db <= SILENT_DB:
			stop()


func _stream_for(path: String) -> AudioStream:
	if not _streams.has(path):
		var mp3: AudioStreamMP3 = load(path) as AudioStreamMP3
		if mp3:
			mp3.loop = true
		_streams[path] = mp3
	return _streams[path]
