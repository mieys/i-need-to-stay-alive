extends Node2D


const BossSfxScript: GDScript = preload("res://scripts/boss_sfx.gd")
const STEP_FRAMES := [1]
const MAX_DISTANCE := 1000.0

var _players: Array[AudioStreamPlayer2D] = []
var _next_player: int = 0
var _last_col: int = -1


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var stream: AudioStream = load(BossSfxScript.DIR + str(BossSfxScript.WENDIGO_STEP[0])) as AudioStream
	if stream == null:
		set_process(false)
		return
	for i in range(2):
		var p := AudioStreamPlayer2D.new()
		p.stream = stream
		p.max_distance = MAX_DISTANCE
		p.volume_db = float(BossSfxScript.WENDIGO_STEP[1])
		add_child(p)
		_players.append(p)


static func step_column(prev_col: int, col: int) -> bool:
	return col != prev_col and STEP_FRAMES.has(col)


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
		var p: AudioStreamPlayer2D = _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
		p.pitch_scale = randf_range(0.94, 1.06)
		p.play()
	_last_col = col
