extends Control

const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const PixeloidBold: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")

const FS := 32
const NUM_FS := 18
const LEFT := 20.0
const WELL_W := 75.0
const WELL_H := 45.0
const ICON := 27.0
const TAB_H := WELL_H
const TOP_FRAC := 0.40
const ROLL_SEC := 0.7
const TICK_STREAM := preload("res://assets/audio/events/crystal_collect.wav")
const TICK_SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11]
const TICK_MIN := 2
const TICK_MAX := 8
const TICK_GAP_MIN := 0.075
const TICK_DB := -11.0
const TICK_FINAL_DB := -7.0
const TICK_VOICES := 4
const POP_SCALE := 2.0
const POP_IN := 0.14
const POP_OUT := 0.35
const GLOW_SIZE := 18

var _tab: PanelContainer
var _tab_count: Label
var _glow: Panel
var _pop_tw: Tween

var _shown: int = 0
var _roll_tw: Tween
var _flash_tw: Tween
var _pending_plus: int = 0
var _plus_queued: bool = false
var _voices: Array[AudioStreamPlayer] = []
var _voice_i: int = 0
var _tick_tw: Tween
var _dock: Rect2 = Rect2()
var _docked: bool = false
var _drawer: Control


func _ready() -> void:
	name = "SoulTab"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_shown = GameManager.run_shards_earned
	_tab_count.text = str(_shown)
	if not GameManager.run_shards_gained.is_connected(_on_gained):
		GameManager.run_shards_gained.connect(_on_gained)
	get_viewport().size_changed.connect(_place)
	_place.call_deferred()
	_apply_disabled.call_deferred()


func _build() -> void:
	_drawer = Control.new()
	_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drawer)
	_tab = PanelContainer.new()
	_tab.add_theme_stylebox_override("panel", HudTrayKit.well(6.0, 0.0))
	_tab.custom_minimum_size = Vector2(WELL_W, WELL_H)
	_tab.mouse_filter = Control.MOUSE_FILTER_PASS
	_tab.tooltip_text = Loc.t("Ruh Kıymığı")
	_drawer.add_child(_tab)
	_glow = Panel.new()
	_glow.show_behind_parent = true
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(HT.SOUL, 0.0)
	gsb.shadow_color = Color(HT.SOUL, 0.9)
	gsb.shadow_size = GLOW_SIZE
	gsb.set_expand_margin_all(9.0)
	_glow.add_theme_stylebox_override("panel", gsb)
	_glow.modulate.a = 0.0
	_tab.add_child(_glow)
	var th := DK.h(6)
	_tab.add_child(th)
	var icon: Control = DK.ShardIcon.new(ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(icon)
	_tab_count = DK.lbl("0", NUM_FS, HT.SOUL)
	_tab_count.add_theme_font_override("font", PixeloidBold)
	_tab_count.add_theme_color_override("font_outline_color", HT.OUTLINE)
	_tab_count.add_theme_constant_override("outline_size", 0)
	_tab_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tab_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_tab_count)


func dock_to(well_rect: Rect2) -> void:
	_dock = well_rect
	_docked = true
	_place()


func _place() -> void:
	if not is_inside_tree():
		return
	if not _docked:
		_tab.position = Vector2(LEFT, roundf(get_viewport_rect().size.y * TOP_FRAC))
		return
	_tab.custom_minimum_size = _dock.size
	_tab.position = _dock.position
	_tab.size = _dock.size


func _apply_disabled() -> void:
	if not is_instance_valid(_tab_count) or not _shards_disabled():
		return
	_tab_count.add_theme_color_override("font_color", HT.DIM)
	_tab.tooltip_text = Loc.t("Bu modda kıymık yazılmaz")


func _on_gained(amount: int, _reason: String) -> void:
	_roll_to(GameManager.run_shards_earned)
	_pending_plus += amount
	if not _plus_queued:
		_plus_queued = true
		_flush_plus.call_deferred()


func _roll_to(target: int) -> void:
	if _roll_tw and _roll_tw.is_valid():
		_roll_tw.kill()
	_roll_tw = create_tween()
	_roll_tw.tween_method(_set_shown, _shown, target, ROLL_SEC)


func _set_shown(v: int) -> void:
	_shown = v
	_tab_count.text = str(v)


func _flush_plus() -> void:
	_plus_queued = false
	if _pending_plus > 0 and is_instance_valid(_tab):
		_pop()
		_float_plus(_pending_plus)
		_flash()
		_play_ticks(_pending_plus)
	_pending_plus = 0


static func tick_plan(amount: int) -> Array:
	var n: int = clampi(amount, TICK_MIN, TICK_MAX)
	var out: Array = []
	for i in range(n - 1):
		out.append([TICK_SCALE[i], TICK_DB])
	out.append([12, TICK_FINAL_DB])
	return out


func _play_ticks(amount: int) -> void:
	if _voices.is_empty():
		for i in range(TICK_VOICES):
			var p := AudioStreamPlayer.new()
			p.stream = TICK_STREAM
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			_voices.append(p)
	if _tick_tw and _tick_tw.is_valid():
		_tick_tw.kill()
	var plan: Array = tick_plan(amount)
	var gap: float = maxf(TICK_GAP_MIN, ROLL_SEC / float(plan.size()))
	_tick_tw = create_tween()
	for i in range(plan.size()):
		if i > 0:
			_tick_tw.tween_interval(gap)
		_tick_tw.tween_callback(_tick.bind(int(plan[i][0]), float(plan[i][1])))


func _tick(semitones: int, db: float) -> void:
	var p: AudioStreamPlayer = _voices[_voice_i % _voices.size()]
	_voice_i += 1
	p.pitch_scale = pow(2.0, float(semitones) / 12.0)
	p.volume_db = db
	p.play()


func _float_plus(amount: int) -> void:
	var l := DK.lbl("+%d" % amount, FS, HT.SOUL, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", HT.DEEP)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	l.size = Vector2(WELL_W, 36)
	l.z_index = 1
	var start := Vector2(_drawer.position.x + _tab.position.x, _tab.position.y + _tab.size.y * POP_SCALE + 42.0)
	l.position = start
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", start.y - 42.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)


func _pop() -> void:
	if _pop_tw and _pop_tw.is_valid():
		_pop_tw.kill()
	_tab.pivot_offset = Vector2(_tab.size.x * 0.5, 0.0)
	_tab.z_index = 1
	_pop_tw = _tab.create_tween()
	_pop_tw.tween_property(_tab, "scale", Vector2.ONE * POP_SCALE, POP_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tw.parallel().tween_property(_glow, "modulate:a", 1.0, POP_IN)
	var beat: float = ROLL_SEC / 4.0
	for i in range(2):
		_pop_tw.tween_property(_glow, "modulate:a", 0.45, beat).set_trans(Tween.TRANS_SINE)
		_pop_tw.tween_property(_glow, "modulate:a", 1.0, beat).set_trans(Tween.TRANS_SINE)
	_pop_tw.tween_property(_tab, "scale", Vector2.ONE, POP_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_pop_tw.parallel().tween_property(_glow, "modulate:a", 0.0, POP_OUT + 0.25)
	_pop_tw.tween_callback(func() -> void: _tab.z_index = 0)


func _flash() -> void:
	if _flash_tw and _flash_tw.is_valid():
		_flash_tw.kill()
	_tab.modulate = Color(1.6, 1.35, 1.7)
	_flash_tw = _tab.create_tween()
	_flash_tw.tween_property(_tab, "modulate", Color.WHITE, 0.6)


func _shards_disabled() -> bool:
	var main: Node = get_tree().current_scene if is_inside_tree() else null
	if main and main.has_method("_record_skip_reason"):
		var why: String = str(main.call("_record_skip_reason"))
		return why != "" and why != "headless"
	return false
