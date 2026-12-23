extends Node


const STREAMS: Array[AudioStream] = [
	preload("res://assets/audio/gun/sekme/sekme_1.wav"),
	preload("res://assets/audio/gun/sekme/sekme_2.wav"),
	preload("res://assets/audio/gun/sekme/sekme_3.wav"),
	preload("res://assets/audio/gun/sekme/sekme_4.wav"),
	preload("res://assets/audio/gun/sekme/sekme_5.wav"),
]
const VOLUME_DB := -6.0
const MAX_VOICES := 6
const MAX_DISTANCE := 1000.0

static var _instance: Node = null
static var _last: int = -1

var _voices: Array[AudioStreamPlayer2D] = []
var _next: int = 0


static func pick() -> int:
	var i: int = randi() % STREAMS.size()
	if i == _last:
		i = (i + 1 + randi() % (STREAMS.size() - 1)) % STREAMS.size()
	_last = i
	return i


static func play(tree: SceneTree, pos: Vector2) -> void:
	if tree == null:
		return
	if _instance == null or not is_instance_valid(_instance):
		_instance = (load("res://scripts/sekme_sound.gd") as GDScript).new()
		_instance.name = "SekmeSound"
		tree.root.add_child(_instance)
	_instance.call("_play_at", pos)


func _init() -> void:
	for i in range(MAX_VOICES):
		var p := AudioStreamPlayer2D.new()
		p.max_distance = MAX_DISTANCE
		p.volume_db = VOLUME_DB
		add_child(p)
		_voices.append(p)


func _play_at(pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var v: AudioStreamPlayer2D = _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = STREAMS[pick()]
	v.global_position = pos
	v.pitch_scale = randf_range(0.95, 1.06)
	v.play()
