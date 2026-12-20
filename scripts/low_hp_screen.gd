extends CanvasLayer


const HudTheme := preload("res://scripts/hud_theme.gd")
const GRADE_SHADER: Shader = preload("res://shaders/low_hp_grade.gdshader")
const FILTER_SHADER: Shader = preload("res://shaders/low_hp_screen_mul.gdshader")
const SHADER: Shader = preload("res://shaders/low_hp_screen.gdshader")

const EDGE_START := 0.30
const EDGE_FULL := 0.05
const WASH_START := 0.12
const WASH_FULL := 0.04
const HEART_START := 0.30
const HEART_FULL := 0.05
const BPM_MIN := 60.0
const BPM_MAX := 130.0
const BPM_RISE := 70.0
const BPM_FALL := 25.0
const VOLUME_MIN_DB := -20.0
const VOLUME_MAX_DB := -12.0
const HEART_FADE_IN := 0.15
const HEART_FADE_OUT := 1.5
const VISUAL_RISE := 3.0
const VISUAL_FALL := 0.9
const BEAT_PEAK := 0.07
const BEAT_END := 0.55
const BEAT_END_SHARE := 0.92

const BEATS_SLOW: Array[AudioStream] = [
	preload("res://assets/audio/kalp/kalp_yavas_1.wav"),
	preload("res://assets/audio/kalp/kalp_yavas_2.wav"),
	preload("res://assets/audio/kalp/kalp_yavas_3.wav"),
]
const BEATS_MID: Array[AudioStream] = [
	preload("res://assets/audio/kalp/kalp_orta_1.wav"),
	preload("res://assets/audio/kalp/kalp_orta_2.wav"),
	preload("res://assets/audio/kalp/kalp_orta_3.wav"),
]
const BEATS_FAST: Array[AudioStream] = [
	preload("res://assets/audio/kalp/kalp_hizli_1.wav"),
	preload("res://assets/audio/kalp/kalp_hizli_2.wav"),
	preload("res://assets/audio/kalp/kalp_hizli_3.wav"),
]
const BEATS_PANIC: Array[AudioStream] = [
	preload("res://assets/audio/kalp/kalp_cok_hizli_1.wav"),
	preload("res://assets/audio/kalp/kalp_cok_hizli_2.wav"),
	preload("res://assets/audio/kalp/kalp_cok_hizli_3.wav"),
]

var player: Node = null
var edge: float = 0.0
var wash: float = 0.0
var death: float = 0.0
var bpm: float = BPM_MIN
var heart_gain: float = 0.0
var beats_played: int = 0

var _phase: float = 1.0
var _beat_age: float = 10.0
var _variant: int = 0
var _copy: BackBufferCopy = null
var _rects: Array[ColorRect] = []
var _mats: Array[ShaderMaterial] = []
var _players: Array[AudioStreamPlayer] = []


static func _level(ratio: float, start: float, full: float) -> float:
	return clampf((start - ratio) / (start - full), 0.0, 1.0)


static func edge_for_ratio(ratio: float) -> float:
	return _level(ratio, EDGE_START, EDGE_FULL)


static func wash_for_ratio(ratio: float) -> float:
	return _level(ratio, WASH_START, WASH_FULL)


static func heart_for_ratio(ratio: float) -> float:
	return _level(ratio, HEART_START, HEART_FULL)


static func bpm_for_ratio(ratio: float) -> float:
	return lerpf(BPM_MIN, BPM_MAX, heart_for_ratio(ratio))


static func beats_for_bpm(rate: float) -> Array[AudioStream]:
	if rate < 93.0:
		return BEATS_SLOW
	if rate < 118.0:
		return BEATS_MID
	if rate < 148.0:
		return BEATS_FAST
	return BEATS_PANIC


func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_copy = BackBufferCopy.new()
	_copy.name = "LowHpCopy"
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copy.visible = false
	add_child(_copy)
	_add_rect("LowHpGrade", GRADE_SHADER)
	_add_rect("LowHpFilter", FILTER_SHADER)
	_add_rect("LowHpTint", SHADER)
	_mats[2].set_shader_parameter("edge_color", HudTheme.BLOOD_EDGE)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "Heart%d" % i
		add_child(p)
		_players.append(p)


func _add_rect(rect_name: String, shader: Shader) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var rect := ColorRect.new()
	rect.name = rect_name
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	rect.visible = false
	add_child(rect)
	_rects.append(rect)
	_mats.append(mat)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	var alive: bool = _is_alive()
	var dead: bool = _is_waiting_respawn()
	var ratio: float = _ratio() if alive else (0.0 if dead else 1.0)
	_tick_heart(delta, ratio, alive)
	_tick_visual(delta, ratio, dead)


func _is_alive() -> bool:
	if player == null or not is_instance_valid(player) or GameManager.is_game_over:
		return false
	return not bool(player.get("is_dead")) and not bool(player.get("is_downed"))


func _is_waiting_respawn() -> bool:
	if player == null or not is_instance_valid(player) or GameManager.is_game_over or _victory_shown():
		return false
	return bool(player.get("is_dead")) or bool(player.get("is_downed"))


func _ratio() -> float:
	var mh: float = float(player.get("max_health"))
	if mh <= 0.0:
		return 1.0
	return clampf(float(player.get("health")) / mh, 0.0, 1.0)


func _tick_heart(delta: float, ratio: float, alive: bool) -> void:
	_beat_age += delta
	if not alive:
		_stop_heart()
		return
	var on: bool = ratio < HEART_START and not bool(player.call("is_safe_zone_frozen")) and not _victory_shown()
	heart_gain = move_toward(heart_gain, 1.0 if on else 0.0, delta / (HEART_FADE_IN if on else HEART_FADE_OUT))
	if heart_gain <= 0.02:
		bpm = BPM_MIN
		_phase = 1.0
		return
	var target: float = bpm_for_ratio(ratio)
	bpm = move_toward(bpm, target, delta * (BPM_RISE if target > bpm else BPM_FALL))
	_phase += delta * bpm / 60.0
	if _phase >= 1.0:
		_phase = fmod(_phase, 1.0)
		_play_beat()


func _victory_shown() -> bool:
	var overlay = get_parent().get("_victory_overlay") if get_parent() != null else null
	return overlay != null and is_instance_valid(overlay)


func _play_beat() -> void:
	var set_: Array[AudioStream] = beats_for_bpm(bpm)
	_variant = (_variant + 1) % set_.size()
	var p: AudioStreamPlayer = _players[beats_played % _players.size()]
	p.stream = set_[_variant]
	var strength: float = (bpm - BPM_MIN) / (BPM_MAX - BPM_MIN)
	p.volume_db = lerpf(VOLUME_MIN_DB, VOLUME_MAX_DB, strength) + linear_to_db(heart_gain)
	p.play()
	beats_played += 1
	_beat_age = 0.0


func _stop_heart() -> void:
	if heart_gain <= 0.0:
		return
	heart_gain = 0.0
	bpm = BPM_MIN
	_phase = 1.0
	for p: AudioStreamPlayer in _players:
		p.stop()


func beat_pulse() -> float:
	var end: float = minf(BEAT_END, 60.0 / bpm * BEAT_END_SHARE)
	return smoothstep(0.0, BEAT_PEAK, _beat_age) * (1.0 - smoothstep(BEAT_PEAK, end, _beat_age)) * heart_gain


func _tick_visual(delta: float, ratio: float, dead: bool) -> void:
	death = _approach(death, 1.0 if dead else 0.0, delta)
	edge = _approach(edge, edge_for_ratio(ratio), delta)
	wash = _approach(wash, wash_for_ratio(ratio), delta)
	var on: bool = edge > 0.001 or wash > 0.001 or death > 0.001
	_copy.visible = on
	for rect: ColorRect in _rects:
		rect.visible = on
	if not on:
		return
	var pulse: float = maxf(beat_pulse(), death)
	var size: Vector2 = _rects[0].size
	var aspect: float = size.x / maxf(size.y, 1.0)
	var focus: Vector2 = Vector2(0.5, 0.5) if dead else _focus_uv(size)
	for mat: ShaderMaterial in _mats:
		mat.set_shader_parameter("edge", edge)
		mat.set_shader_parameter("wash", wash)
		mat.set_shader_parameter("death", death)
		mat.set_shader_parameter("beat", pulse)
		mat.set_shader_parameter("aspect", aspect)
		mat.set_shader_parameter("focus", focus)


func _focus_uv(size: Vector2) -> Vector2:
	var body := player as CanvasItem
	if body == null or not is_instance_valid(body) or size.x <= 0.0 or size.y <= 0.0:
		return Vector2(0.5, 0.5)
	return body.get_global_transform_with_canvas().origin / size


static func _approach(value: float, target: float, delta: float) -> float:
	return move_toward(value, target, delta * (VISUAL_RISE if target > value else VISUAL_FALL))
