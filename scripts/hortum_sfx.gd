extends AudioStreamPlayer2D

const AudioBuses := preload("res://scripts/audio_buses.gd")
const LOOP: AudioStreamOggVorbis = preload("res://assets/audio/lyra/hortum_loop.ogg")
const GROUP_DB := -14.0
const FADE_IN := 0.6
const FADE_OUT := 0.7
const PITCHES := [1.0, 0.96, 1.04, 0.98, 1.02]
const PHASE_STEP := 0.382

static var _live: Array = []
static var _spawned: int = 0

var remote: bool = false
var source: AudioStream = null
var base_db: float = GROUP_DB
var _gain: float = 0.0
var _stopping: bool = false


func _ready() -> void:
	var slot: int = _spawned
	_spawned += 1
	var loop: AudioStream = source
	if loop == null:
		var ogg: AudioStreamOggVorbis = LOOP.duplicate()
		ogg.loop = true
		loop = ogg
	stream = loop
	max_distance = 1500.0
	pitch_scale = PITCHES[slot % PITCHES.size()]
	if source != null:
		pitch_scale = clampf(pitch_scale, 0.97, 1.03)
	_live.append(self)
	_apply_volume()
	play(fposmod(float(slot) * PHASE_STEP, 1.0) * loop.get_length())


func _exit_tree() -> void:
	_live.erase(self)


func fade_out() -> void:
	_stopping = true
	_live.erase(self)


func _process(delta: float) -> void:
	if _stopping:
		_gain = move_toward(_gain, 0.0, delta / FADE_OUT)
		if _gain <= 0.0:
			stop()
			set_process(false)
	else:
		_gain = move_toward(_gain, 1.0, delta / FADE_IN)
	_apply_volume()


func _apply_volume() -> void:
	var share: float = -10.0 * log(maxf(1.0, float(_live.size()))) / log(10.0)
	var db: float = base_db + share + (AudioBuses.remote_weapon_db() if remote else 0.0)
	volume_db = db + linear_to_db(maxf(_gain, 0.0001))
