extends AudioStreamPlayer

const MUSIC_PATH := "res://assets/audio/boss_music_haunted_woods.wav"
const LowHpMusicScript := preload("res://scripts/low_hp_music.gd")
const PLAY_DB := -9.94
const KARDES_TRACK := "res://assets/audio/boss_music_in_a_heartbeat.mp3"
const BOSS_TRACKS := {
	"gonca1": "res://assets/audio/boss_music_tikopia.mp3",
	"kardes_kilic1": KARDES_TRACK, "kardes_ok1": KARDES_TRACK, "kardes_buyu1": KARDES_TRACK,
}
const SILENT_DB := -60.0
const FADE_IN_SEC := 1.5
const FADE_OUT_SEC := 3.0
const CHECK_INTERVAL := 0.25

var _check_left: float = 0.0
var _boss_alive: bool = false
var _default_stream: AudioStream = null
var _track_streams: Dictionary = {}
var _current_track: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var stream_res: AudioStreamWAV = load(MUSIC_PATH) as AudioStreamWAV
	if stream_res:
		stream = stream_res
		_default_stream = stream_res
	volume_db = SILENT_DB
	bus = preload("res://scripts/audio_buses.gd").music_bus()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_boss_alive = _any_boss_alive()
		if _boss_alive:
			_select_track()
	if _boss_alive:
		if not playing and stream:
			play(0.0)
		var ducked: bool = LowHpMusicScript.is_active_in(get_tree())
		var target: float = SILENT_DB if ducked else PLAY_DB
		var fade_sec: float = FADE_OUT_SEC if ducked else FADE_IN_SEC
		volume_db = move_toward(volume_db, target, (PLAY_DB - SILENT_DB) / fade_sec * delta)
	elif playing:
		volume_db = move_toward(volume_db, SILENT_DB, (PLAY_DB - SILENT_DB) / FADE_OUT_SEC * delta)
		if volume_db <= SILENT_DB:
			stop()


func _any_boss_alive() -> bool:
	for b in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get("is_dead") != true:
			return true
	return false


func _select_track() -> void:
	var want: String = ""
	for b in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get("is_dead") != true:
			var path: String = str(BOSS_TRACKS.get(str(b.get_meta(&"boss_id", "")), ""))
			if path != "":
				want = path
				break
	if want == _current_track:
		return
	_current_track = want
	var s: AudioStream = _default_stream
	if want != "":
		if not _track_streams.has(want):
			var mp3: AudioStreamMP3 = load(want) as AudioStreamMP3
			if mp3:
				mp3.loop = true
			_track_streams[want] = mp3
		if _track_streams[want] != null:
			s = _track_streams[want]
	if s != null and s != stream:
		var was_playing: bool = playing
		stream = s
		if was_playing:
			play(0.0)
