extends AudioStreamPlayer

const MapProfilesShowcase := preload("res://scripts/map_profiles.gd")
const MUSIC_PATH := "res://assets/audio/menu_music_for_originz.mp3"
const PLAY_DB := -10.0
const SILENT_DB := -60.0
const FADE_IN_SEC := 0.15
const FADE_OUT_SEC := 1.2
const CHECK_INTERVAL := 0.0
const SELECT_TRACK := "res://assets/audio/map_select_music_a_mission.mp3"
const SELECT_DB := -7.0
const SELECT_FADE_OUT_SEC := 2.0
const LOADING_SCENE := "res://scenes/loading_screen.tscn"
const MAX_STEP := 0.1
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
var _map_held: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_music")
	stream = _stream_for(MUSIC_PATH)
	volume_db = SILENT_DB
	bus = preload("res://scripts/audio_buses.gd").music_bus()


func _process(delta: float) -> void:
	delta = minf(delta, MAX_STEP)
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var scene: Node = get_tree().current_scene
		if scene != null and not MapProfilesShowcase.showcase_on:
			_want_track = _track_for(scene.scene_file_path)
			_want = _want_track != ""
	var play_db: float = SELECT_DB if _track == SELECT_TRACK else PLAY_DB
	var fade_out: float = SELECT_FADE_OUT_SEC if _track == SELECT_TRACK else FADE_OUT_SEC
	var out_step: float = (play_db - SILENT_DB) / fade_out * delta
	if _want and playing and _want_track != _track:
		volume_db = move_toward(volume_db, SILENT_DB, out_step)
		if volume_db <= SILENT_DB:
			stop()
	elif _want:
		if not playing and _want_track != _track:
			_track = _want_track
			stream = _stream_for(_track)
			play_db = SELECT_DB if _track == SELECT_TRACK else PLAY_DB
		if not playing and stream:
			play(0.0)
		volume_db = move_toward(volume_db, play_db, (play_db - SILENT_DB) / FADE_IN_SEC * delta)
	elif playing:
		volume_db = move_toward(volume_db, SILENT_DB, out_step)
		if volume_db <= SILENT_DB:
			stop()


func release_map_music() -> void:
	_map_held = false


func _track_for(scene_path: String) -> String:
	var map_screen: Node = get_tree().get_first_node_in_group("world_map_screen")
	if map_screen != null and not map_screen.is_queued_for_deletion():
		_map_held = true
		return SELECT_TRACK
	if _map_held and scene_path == LOADING_SCENE:
		return SELECT_TRACK
	_map_held = false
	return str(MENU_SCENES.get(scene_path, ""))


func _stream_for(path: String) -> AudioStream:
	if not _streams.has(path):
		var mp3: AudioStreamMP3 = load(path) as AudioStreamMP3
		if mp3:
			mp3.loop = true
		_streams[path] = mp3
	return _streams[path]
