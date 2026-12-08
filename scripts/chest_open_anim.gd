extends Control


signal burst
signal finished

const ChestArt := preload("res://scripts/chest_art.gd")
const FRAME := ChestArt.FRAME_PX
const BOX := 384.0
const TEXEL_SCALE := 8
const BASE_FRAC := 84.0 / 96.0
const BURST_FRAME := 8
const HOLD_AFTER := 0.3
const TIMELINE := [
	[0, 0.18], [1, 0.12], [2, 0.08], [3, 0.08],
	[4, 0.14], [5, 0.12], [6, 0.12], [7, 0.14],
	[8, 0.55],
]
const SHAKE := {4: -1.0, 5: 1.0, 6: -1.0, 7: 1.0}
const LIGHT_COLORS := [Color("#e6ebf2"), Color("#9cc4ff"), Color("#dcb0ff"), Color("#ffc65a")]
const ELITE_LIGHT := Color("#c77dff")

const SFX_KNOCK := preload("res://Sound FX Starter Pack Vol. 1/Motions and Impacts/Impact Redwood.wav")
const SFX_COINS := preload("res://Sound FX Starter Pack Vol. 1/Medieval/Loot Gold.wav")
const SFX_REWARD := preload("res://Sound FX Starter Pack Vol. 1/Hollywood/Reward.wav")
const SFX_ELITE := preload("res://Sound FX Starter Pack Vol. 1/Magic/Magic Seal.wav")

var _sheet: Texture2D = null
var _light: Color = Color.WHITE
var _elite: bool = false
var _tier: int = 1
var _rect: TextureRect = null
var _atlas: AtlasTexture = null
var _home: Vector2 = Vector2.ZERO
var _step: int = -1
var _t: float = 0.0
var _last_us: int = 0
var _hold_left: float = -1.0
var _burst_sent: bool = false
var _done: bool = false
var skipped: bool = false
var chime_on_burst: bool = true


func setup(elite: bool, reward_tier: int = 1, _kademe_band: int = 0) -> void:
	_elite = elite
	_tier = clampi(reward_tier, 1, 4)
	_sheet = ChestArt.sheet(elite)
	_light = ELITE_LIGHT if elite else LIGHT_COLORS[_tier - 1]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(BOX, BOX)
	if _sheet == null:
		setup(false, 1)
	_build_chest_rect(Vector2(FRAME, FRAME) * TEXEL_SCALE,
			Vector2((BOX - FRAME * TEXEL_SCALE) * 0.5, BOX * BASE_FRAC - ChestArt.CHEST_ANCHOR_PX.y * TEXEL_SCALE))
	_advance(0)


func _build_chest_rect(sz: Vector2, pos: Vector2) -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = _sheet
	_rect = TextureRect.new()
	_rect.texture = _atlas
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.size = sz
	_rect.position = pos
	_rect.pivot_offset = sz * 0.5
	_home = pos
	add_child(_rect)


func _show_step(step_id: int) -> void:
	var f: int = ChestArt.FRAME_OPEN if step_id >= BURST_FRAME else ChestArt.FRAME_CLOSED
	_atlas.region = Rect2(f * FRAME, 0, FRAME, FRAME)
	_rect.position = _home + Vector2(float(SHAKE.get(step_id, 0.0)) * TEXEL_SCALE, 0.0)


func _advance(step: int) -> void:
	_step = step
	_t = 0.0
	if step >= TIMELINE.size():
		_hold_left = HOLD_AFTER
		_show_step(BURST_FRAME)
		return
	var f: int = int(TIMELINE[step][0])
	_show_step(f)
	if f == 4 or f == 6:
		_play(SFX_KNOCK, -10.0, 1.5 if f == 4 else 1.7)
	if f == BURST_FRAME:
		_on_burst()


func _process(_delta: float) -> void:
	if _done:
		return
	var now: int = Time.get_ticks_usec()
	var dt: float = 0.0 if _last_us == 0 else float(now - _last_us) / 1000000.0
	_last_us = now
	if _hold_left >= 0.0:
		_hold_left -= dt
		if _hold_left < 0.0:
			_finish()
		return
	_t += dt
	while _hold_left < 0.0 and _t >= float(TIMELINE[_step][1]):
		var carry: float = _t - float(TIMELINE[_step][1])
		_advance(_step + 1)
		_t = carry


func skip() -> void:
	if _done or _hold_left >= 0.0:
		return
	skipped = true
	if not _burst_sent:
		_on_burst()
	_advance(TIMELINE.size())
	_hold_left = 0.12


func _input(event: InputEvent) -> void:
	if _done or _hold_left >= 0.0 or not is_visible_in_tree():
		return
	var pressed: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func _on_burst() -> void:
	if _burst_sent:
		return
	_burst_sent = true
	_play(SFX_COINS, -2.0, 1.0)
	if chime_on_burst:
		play_reward_chime(get_tree(), _tier, _elite)
	_flash_screen()
	var tw := create_tween()
	for off: Vector2 in [Vector2(-6, 3), Vector2(5, -3), Vector2(-3, 2), Vector2.ZERO]:
		tw.tween_property(_rect, "position", _home + off, 0.035)
	var pop := create_tween()
	pop.tween_property(_rect, "scale", Vector2(1.08, 1.08), 0.06)
	pop.tween_property(_rect, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst.emit()


func _flash_screen() -> void:
	var layer: Node = get_parent()
	while layer != null and not (layer is CanvasLayer):
		layer = layer.get_parent()
	if layer == null:
		return
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(_light.r, _light.g, _light.b, 0.32 if _elite or _tier >= 3 else 0.22)
	layer.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_callback(flash.queue_free)


static func play_reward_chime(tree: SceneTree, reward_tier: int, elite: bool) -> void:
	if elite:
		_play_on_root(tree, SFX_ELITE, -7.0, 1.0)
	else:
		var t: int = clampi(reward_tier, 1, 4)
		_play_on_root(tree, SFX_REWARD, -8.0 + float(t), 0.94 + 0.04 * float(t))


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	_play_on_root(get_tree(), stream, volume_db, pitch)


static func _play_on_root(tree: SceneTree, stream: AudioStream, volume_db: float, pitch: float) -> void:
	if tree == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _finish() -> void:
	_done = true
	_show_step(BURST_FRAME)
	finished.emit()
