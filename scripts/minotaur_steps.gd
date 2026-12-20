extends Node2D


const MathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const MAX_DISTANCE := 1000.0

var _streams: Array[AudioStream] = []
var _players: Array[AudioStreamPlayer2D] = []
var _next_player: int = 0
var _last_col: int = -1
var _last_pick: int = -1


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for i in range(MathScript.STEP_SFX_COUNT):
		var s: AudioStream = load(MathScript.STEP_SFX % (i + 1)) as AudioStream
		if s != null:
			_streams.append(s)
	for i in range(2):
		var p := AudioStreamPlayer2D.new()
		p.max_distance = MAX_DISTANCE
		p.volume_db = MathScript.STEP_SFX_DB
		add_child(p)
		_players.append(p)
	if _streams.is_empty():
		set_process(false)


static func step_column(prev_col: int, col: int) -> bool:
	return col != prev_col and MathScript.STEP_FRAMES.has(col)


func _process(_delta: float) -> void:
	var e: Node = get_parent()
	if e == null or e.get("is_dead") == true:
		_last_col = -1
		return
	var fs: Sprite2D = e.get("frame_sprite") as Sprite2D
	if fs == null or fs.texture == null or fs.texture != e.get("walk_texture"):
		_last_col = -1
		return
	var col: int = fs.frame % maxi(fs.hframes, 1)
	if step_column(_last_col, col) and _last_col >= 0:
		_play_step()
	_last_col = col


func _play_step() -> void:
	var pick: int = randi() % _streams.size()
	if pick == _last_pick and _streams.size() > 1:
		pick = (pick + 1) % _streams.size()
	_last_pick = pick
	var p: AudioStreamPlayer2D = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[pick]
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()
