extends AnimatedSprite2D


const FRAME_COUNT := 13
const INTRO_END := 3
const LOOP_START := 3
const LOOP_END := 9
const OUTRO_START := 9

const INTRO_TIME := 0.35
const OUTRO_TIME := 0.45
const LOOP_FRAME_TIME := 0.09

const AURA_OPACITY := 1.0

const FOOT_LEVEL := 55.0

var _duration: float = 6.0
var _elapsed: float = 0.0
var _loop_timer: float = 0.0
var _loop_forward: bool = true
var _loop_frame: int = LOOP_START
var _stopping: bool = false
var _outro_elapsed: float = 0.0


func _ready() -> void:
	animation = "all"
	frame = 0
	modulate.a = AURA_OPACITY
	position = Vector2.ZERO
	var tex: Texture2D = sprite_frames.get_frame_texture("all", 0) if sprite_frames else null
	if tex:
		var scaled_height: float = tex.get_size().y * scale.y
		position = Vector2(0.0, FOOT_LEVEL - scaled_height * 0.5)


func setup(duration: float) -> void:
	_duration = max(duration, 0.1)


func stop_aura() -> void:
	if _stopping:
		return
	_stopping = true
	_outro_elapsed = 0.0


func _process(delta: float) -> void:
	_elapsed += delta

	if _elapsed <= INTRO_TIME:
		var t: float = _elapsed / INTRO_TIME
		frame = clampi(int(round(t * float(INTRO_END))), 0, INTRO_END)
		return

	if not _stopping and _elapsed >= _duration - OUTRO_TIME:
		_stopping = true
		_outro_elapsed = 0.0

	if _stopping:
		_outro_elapsed += delta
		var ot: float = _outro_elapsed / OUTRO_TIME
		var f: int = OUTRO_START + int(round(clampf(ot, 0.0, 1.0) * float(FRAME_COUNT - 1 - OUTRO_START)))
		frame = clampi(f, OUTRO_START, FRAME_COUNT - 1)
		if ot >= 1.0:
			queue_free()
		return

	_loop_timer -= delta
	if _loop_timer <= 0.0:
		_loop_timer = LOOP_FRAME_TIME
		if _loop_forward:
			_loop_frame += 1
			if _loop_frame >= LOOP_END:
				_loop_frame = LOOP_END
				_loop_forward = false
		else:
			_loop_frame -= 1
			if _loop_frame <= LOOP_START:
				_loop_frame = LOOP_START
				_loop_forward = true
		frame = _loop_frame
