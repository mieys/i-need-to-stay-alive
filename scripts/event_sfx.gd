extends Node


const DIR := "res://assets/audio/events/"

const SOUNDS := {
	&"mission_start": [8.0, 1.0],
	&"mission_success": [-4.0, 1.0],
	&"mission_fail": [-5.0, 1.0],
	&"merchant_arrive": [-6.0, 2.0],
	&"merchant_leave": [-7.0, 2.0],
	&"shop_open": [-8.0, 0.3],
	&"boss": [-4.0, 4.0],
	&"minotaur_birth": [-3.0, 4.0],
	&"balkabagi_birth": [-4.0, 4.0],
	&"gold_gift": [-5.0, 0.4],
	&"chat": [-10.0, 0.25],
	&"ally_down": [-6.0, 0.6],
	&"self_down": [-4.0, 1.0],
	&"revive": [-4.0, 1.0],
	&"game_over": [-4.0, 3.0],
	&"crystal_collect": [-8.0, 0.05],
	&"horn": [-4.0, 4.0],
}
const PATHS := {&"horn": "res://assets/audio/boss/minotaur_horn.wav"}
const MAX_VOICES := 4

static var _instance: Node = null
static var _streams: Dictionary = {}
static var _last_play: Dictionary = {}

var _voices: Array[AudioStreamPlayer] = []


static func play(tree: SceneTree, key: StringName) -> void:
	if tree == null or not SOUNDS.has(key) or DisplayServer.get_name() == "headless":
		return
	var now: int = Time.get_ticks_msec()
	var cfg: Array = SOUNDS[key]
	if now - int(_last_play.get(key, -1000000)) < int(float(cfg[1]) * 1000.0):
		return
	var stream: AudioStream = _stream_for(key)
	if stream == null:
		return
	if _instance == null or not is_instance_valid(_instance):
		_instance = (load("res://scripts/event_sfx.gd") as GDScript).new()
		_instance.name = "EventSfx"
		tree.root.add_child(_instance)
	var voice: AudioStreamPlayer = _instance.call("_free_voice") as AudioStreamPlayer
	if voice == null:
		return
	_last_play[key] = now
	voice.stream = stream
	voice.volume_db = float(cfg[0])
	voice.play()


static func _stream_for(key: StringName) -> AudioStream:
	if _streams.has(key):
		return _streams[key]
	var path: String = str(PATHS.get(key, DIR + String(key) + ".wav"))
	var s: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	_streams[key] = s
	return s


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(MAX_VOICES):
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_voices.append(p)


func _free_voice() -> AudioStreamPlayer:
	var oldest: AudioStreamPlayer = null
	for v in _voices:
		if not v.playing:
			return v
		if oldest == null or v.get_playback_position() > oldest.get_playback_position():
			oldest = v
	return oldest
