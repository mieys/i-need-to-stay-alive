extends Node2D

const AudioBuses := preload("res://scripts/audio_buses.gd")


@export var streams: Array[AudioStream] = []
@export var volume_db: float = -10.0
@export var max_distance: float = 1500.0
var start_at: float = 0.0

var _players: Array[AudioStreamPlayer2D] = []


func _ready() -> void:
	for s in streams:
		var p := AudioStreamPlayer2D.new()
		p.stream = s
		p.volume_db = volume_db
		p.max_distance = max_distance
		add_child(p)
		_players.append(p)


func play_swing() -> AudioStreamPlayer2D:
	if _players.is_empty():
		return null
	var p: AudioStreamPlayer2D = _players[randi() % _players.size()]
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play(start_at)
	return p


func set_rim_muffled(on: bool) -> void:
	for p: AudioStreamPlayer2D in _players:
		AudioBuses.route_rim_sound(p, on)
