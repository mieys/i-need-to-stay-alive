extends Control

const HT := preload("res://scripts/hud_theme.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const Loc := preload("res://scripts/localization.gd")
const KeyPlate := preload("res://scripts/hud_key_plate.gd")
const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")

const P := 3.0
const EAR_X := 24.0
const EAR_H := 54.0
const TUCK := 12.0
const ICON_C := Vector2(27.0, 33.0)
const ICON_PX := 23.0
const TEXT_X := 48.0
const TEXT_GAP := 12.0
const PAD_R := 21.0
const GLOW_R := 27.0
const SLIDE_IN := 0.24
const HOLD := 3.2
const SLIDE_OUT := 0.3
const COUNT_SEC := 0.7
const GLOW_REST := 0.5
const TICK_STREAM := preload("res://assets/audio/events/crystal_collect.wav")
const TICK_SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11]
const TICK_MIN := 2
const TICK_MAX := 8
const TICK_GAP_MIN := 0.075
const TICK_DB := -11.0
const TICK_FINAL_DB := -7.0
const TICK_VOICES := 4

var _ear: Control
var _dock: Rect2 = Rect2()
var _amount: int = 0
var _shown: int = 0
var _text: String = ""
var _best: int = 0
var _reason: String = ""
var _pending_plus: int = 0
var _plus_queued: bool = false
var _glow_a: float = 1.0
var _glow_tex: GradientTexture2D
var _move_tw: Tween
var _tick_tw: Tween
var _glow_tw: Tween
var _voices: Array[AudioStreamPlayer] = []
var _voice_i: int = 0


func _ready() -> void:
	name = "SoulTab"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ear = Control.new()
	_ear.name = "Ear"
	_ear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ear.visible = false
	_ear.draw.connect(_draw_ear)
	add_child(_ear)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(HT.EVO_EDGE.lerp(HT.SOUL, 0.35), 0.75), Color(HT.EVO_EDGE, 0.0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = grad
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	if not GameManager.run_shards_gained.is_connected(_on_gained):
		GameManager.run_shards_gained.connect(_on_gained)


func dock_to(console: Rect2) -> void:
	_dock = console
	if _ear.visible:
		_ear.position = Vector2(_dock.position.x + EAR_X, _open_y())


func _open_y() -> float:
	return _dock.end.y - TUCK


func _hidden_y() -> float:
	return _dock.end.y - TUCK - EAR_H + P


static func reason_text(reason: String, minute: int) -> String:
	var n: int = int(reason.get_slice(":", 1))
	match reason.get_slice(":", 0):
		"time":
			return Loc.t("%d. dakika") % minute
		"tier":
			return Loc.t("Kademe %d") % n
		"layer":
			return Loc.t("Kat %d") % n
		"contract", "quest":
			return Loc.t("Görev")
		"achievement":
			return Loc.t("Başarım")
		"victory":
			return Loc.t("Zafer")
	return Loc.t("Ruh Kıymığı")


func _on_gained(amount: int, reason: String) -> void:
	_pending_plus += amount
	if amount > _best:
		_best = amount
		_reason = reason
	if not _plus_queued:
		_plus_queued = true
		_flush_plus.call_deferred()


func _flush_plus() -> void:
	_plus_queued = false
	var n: int = _pending_plus
	_pending_plus = 0
	_best = 0
	if n <= 0 or not is_inside_tree():
		return
	var from: int = _amount if _ear.visible else 0
	_amount = from + n
	_text = reason_text(_reason, maxi(1, int(GameManager.run_elapsed() / 60.0)))
	_ear.size = Vector2(_ear_width(), EAR_H)
	_slide()
	_pulse()
	_count(from, n)


func _num_w(n: int) -> float:
	return KeyPlate.NUM_FONT.get_string_size("+%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, KeyPlate.NUM_FS).x


func _ear_width() -> float:
	var tw: float = KeyPlate.FONT.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, KeyPlate.FS).x
	return ceilf((TEXT_X + _num_w(_amount) + TEXT_GAP + tw + PAD_R) / 6.0) * 6.0


func _slide() -> void:
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	if not _ear.visible:
		_ear.visible = true
		_ear.position = Vector2(_dock.position.x + EAR_X, _hidden_y())
	_move_tw = create_tween()
	_move_tw.tween_method(_set_ear_y, _ear.position.y, _open_y(), SLIDE_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move_tw.tween_interval(HOLD)
	_move_tw.tween_method(_set_ear_y, _open_y(), _hidden_y(), SLIDE_OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_move_tw.tween_callback(func() -> void: _ear.visible = false)


func _set_ear_y(y: float) -> void:
	_ear.position.y = roundf(y)


func _pulse() -> void:
	if _glow_tw and _glow_tw.is_valid():
		_glow_tw.kill()
	_glow_tw = create_tween()
	_glow_tw.tween_method(_set_glow, 1.0, GLOW_REST, 1.0).set_delay(SLIDE_IN)
	_set_glow(1.0)


func _set_glow(a: float) -> void:
	_glow_a = a
	_ear.queue_redraw()


func _set_shown(v: int) -> void:
	_shown = v
	_ear.queue_redraw()


static func tick_plan(amount: int) -> Array:
	var n: int = clampi(amount, TICK_MIN, TICK_MAX)
	var out: Array = []
	for i in range(n - 1):
		out.append([TICK_SCALE[i], TICK_DB])
	out.append([12, TICK_FINAL_DB])
	return out


func _count(from: int, n: int) -> void:
	if _voices.is_empty():
		for i in range(TICK_VOICES):
			var p := AudioStreamPlayer.new()
			p.stream = TICK_STREAM
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			_voices.append(p)
	if _tick_tw and _tick_tw.is_valid():
		_tick_tw.kill()
	var plan: Array = tick_plan(n)
	var gap: float = maxf(TICK_GAP_MIN, COUNT_SEC / float(plan.size()))
	_tick_tw = create_tween()
	for i in range(plan.size()):
		if i > 0:
			_tick_tw.tween_interval(gap)
		_tick_tw.tween_callback(_tick.bind(int(plan[i][0]), float(plan[i][1]), from + ceili(float(n * (i + 1)) / plan.size())))


func _tick(semitones: int, db: float, shown: int) -> void:
	_set_shown(shown)
	var p: AudioStreamPlayer = _voices[_voice_i % _voices.size()]
	_voice_i += 1
	p.pitch_scale = pow(2.0, float(semitones) / 12.0)
	p.volume_db = db
	p.play()


func _draw_text(font: Font, fs: int, pos: Vector2, t: String, col: Color) -> void:
	for o: Vector2 in KeyPlate.RING:
		_ear.draw_string(font, pos + o * KeyPlate.EDGE, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HT.OUTLINE)
	_ear.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_ear() -> void:
	var r := Rect2(Vector2.ZERO, _ear.size)
	HudTrayFrame._cut(_ear, r, HT.OUTLINE)
	HudTrayFrame._cut(_ear, r.grow(-P), HT.EVO_EDGE)
	_ear.draw_rect(r.grow(-2.0 * P), HT.EVO_FILL)
	_ear.draw_texture_rect(_glow_tex, Rect2(ICON_C - Vector2(GLOW_R, GLOW_R), Vector2(GLOW_R, GLOW_R) * 2.0), false, Color(1.0, 1.0, 1.0, _glow_a))
	DK.ShardIcon.paint(_ear, (ICON_C - Vector2(ICON_PX, ICON_PX) * 0.5).round(), ICON_PX)
	var base: float = ICON_C.y + KeyPlate.CAP * 0.5
	_draw_text(KeyPlate.NUM_FONT, KeyPlate.NUM_FS, Vector2(TEXT_X, base), "+%d" % _shown, HT.SOUL)
	_draw_text(KeyPlate.FONT, KeyPlate.FS, Vector2(TEXT_X + _num_w(_amount) + TEXT_GAP, base - P), _text, HT.DIM)
