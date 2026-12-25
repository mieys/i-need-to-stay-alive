extends CanvasLayer

signal again_pressed
signal closed
signal hatched

const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const Pets := preload("res://scripts/pet_catalog.gd")
const RewardView := preload("res://scripts/chest_reward_view.gd")
const ChestOpenAnim := preload("res://scripts/chest_open_anim.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")
const EggButton := preload("res://scripts/egg_plank_button.gd")
const PARTS := preload("res://assets/ui/ruh_magaza/pet_egg_parts.png")

const TX := 8.0
const ART := 30.0
const CELL := 31.0
const EGG := 0
const CRACK := 1
const HOLE := 4
const NEST_BACK := 5
const NEST_FRONT := 6
const PLATE := [Rect2(0, 32, 7, 5), Vector2(15.5, 12.5)]
const SHELLS := [
	[Rect2(8, 32, 8, 5), Vector2(12.0, 2.5)],
	[Rect2(17, 32, 7, 6), Vector2(19.5, 3.0)],
	[Rect2(25, 32, 7, 6), Vector2(24.5, 5.0)],
	[Rect2(33, 32, 6, 7), Vector2(6.0, 6.5)],
	[Rect2(40, 32, 6, 6), Vector2(11.0, 6.0)],
	[Rect2(47, 32, 7, 6), Vector2(16.5, 7.0)],
	[Rect2(55, 32, 6, 6), Vector2(21.0, 8.0)],
	[Rect2(62, 32, 5, 7), Vector2(26.5, 10.5)],
	[Rect2(68, 32, 6, 9), Vector2(11.0, 13.5)],
	[Rect2(75, 32, 6, 5), Vector2(21.0, 13.5)],
	[Rect2(82, 32, 6, 5), Vector2(26.0, 15.5)],
	[Rect2(89, 32, 8, 5), Vector2(14.0, 16.5)],
	[Rect2(98, 32, 5, 4), Vector2(20.5, 17.0)],
]
const CRUMBS := 26
const KNOCKS := [0.5, 0.95, 1.4]
const KNOCK_SHAKE := [[0.0, -1.0], [0.06, 1.0], [0.12, -1.0], [0.18, 0.0]]
const PEEK_AT := 1.55
const RUMBLE_AT := 2.3
const BURST_AT := 2.65
const LEAP := 0.52
const LEAP_ARC := 190.0
const LAND_AT := BURST_AT + 0.08 + LEAP
const NAME_AT := LAND_AT - 0.1
const DESC_AT := LAND_AT + 0.08
const BUTTONS_AT := LAND_AT + 0.28
const FADE := 0.18
const DONE_AT := BUTTONS_AT + FADE
const GRAVITY := 1500.0
const PET_BOX := 208.0
const SHORT_PET := 170.0
const BACK_DIM := 0.86
const LEAP_CLIPS := ["fly_side", "hop_down", "glide_down", "walk_down", "walk", "idle"]

var again_button: Button = null
var ok_button: Button = null
var name_label: Label = null
var count_label: Label = null
var pet_key: String = ""

var _phone: bool = false
var _cx: float = 960.0
var _base_y: float = 736.0
var _t: float = 0.0
var _root: Control = null
var _font: Font = null
var _light: Control = null
var _egg: Control = null
var _nest_back: Control = null
var _nest_front: Control = null
var _cracks: Array[Control] = []
var _hole: Control = null
var _eyes: Array[ColorRect] = []
var _pet: AnimatedSprite2D = null
var _pet_feet: Vector2 = Vector2.ZERO
var _pet_px: float = 6.0
var _pet_floats: bool = false
var _pet_rest: float = 0.0
var _shards: Control = null
var _pieces: Array[Dictionary] = []
var _reveals: Array = []
var _fired: Dictionary = {}
var _shown: bool = false
var _leaving: bool = false


func setup(key: String, collected: int, total: int, cost: int, block_text: String, phone: bool) -> void:
	pet_key = key
	_phone = phone
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "EggOpen"
	_root.theme = UIKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_to_group(&"gamepad_modal")
	_font = _root.theme.default_font
	_cx = roundf(get_viewport().get_visible_rect().size.x * 0.5)
	_base_y = 690.0 if phone else 736.0
	_build_back()
	_nest_back = _part(NEST_BACK, _root)
	_shards = _layer()
	_build_pet()
	_nest_front = _part(NEST_FRONT, _root)
	_build_egg()
	_shards.draw.connect(_draw_shards)
	_root.move_child(_shards, -1)
	_build_text(collected, total)
	_build_buttons(cost, block_text)
	_apply()


func is_ready_to_choose() -> bool:
	return _shown


func skip() -> void:
	for i in KNOCKS.size():
		_fired["knock%d" % i] = true
	_fired["burst"] = true
	_pieces.clear()
	_t = maxf(_t, DONE_AT)
	_apply()


func _build_back() -> void:
	BgBlur.add_to(_root, BgBlur.GAME_LOD)
	var dim := ColorRect.new()
	dim.color = Color(HT.DEEP, BACK_DIM)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(RewardView.radial(HT.DEEP, 0.9, Vector2(_cx, _base_y - 176.0), 300.0))
	_light = _layer()
	_light.add_child(RewardView._soft_rect(RewardView._cone(), Color(HT.EGG_LIGHT, RewardView.LIGHT_ALPHA), Rect2(_cx - 240.0, _base_y - 522.0, 480.0, 420.0)))
	_light.add_child(RewardView.radial(HT.EGG_LIGHT, RewardView.GLOW_ALPHA, Vector2(_cx, _base_y - 236.0), 270.0))


func _build_egg() -> void:
	_egg = _layer()
	_egg.pivot_offset = Vector2(_cx, _base_y)
	_part(EGG, _egg)
	for i in KNOCKS.size():
		_cracks.append(_part(CRACK + i, _egg))
	_hole = _part(HOLE, _egg)
	for i in 2:
		var eye := ColorRect.new()
		eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_egg.add_child(eye)
		_eyes.append(eye)


func _build_pet() -> void:
	_pet = AnimatedSprite2D.new()
	_pet.sprite_frames = Pets.frames(pet_key)
	_pet.centered = false
	_pet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.add_child(_pet)
	_pet_floats = Pets.is_flying(pet_key) or pet_key == "hayalet"
	var frame: Texture2D = _pet.sprite_frames.get_frame_texture(_idle_clip(), 0)
	var used := Rect2(Vector2.ZERO, frame.get_size())
	var icon: AtlasTexture = Pets.icon(pet_key) as AtlasTexture
	if icon != null and frame is AtlasTexture:
		used = Rect2(icon.region.position - (frame as AtlasTexture).region.position, icon.region.size)
	_pet_px = clampf(floorf(PET_BOX / maxf(used.size.x, used.size.y)), 5.0, 8.0)
	_pet_feet = Vector2(used.get_center().x, used.end.y)
	var sink: float = 12.0 if used.size.y * _pet_px < SHORT_PET else 9.5
	_pet_rest = _base_y - (176.0 if _pet_floats else sink * TX)
	for clip: String in LEAP_CLIPS:
		if _pet.sprite_frames.has_animation(clip):
			_pet.play(clip)
			break


func _idle_clip() -> StringName:
	return Pets.FRAMES[pet_key][1]


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.add_child(c)
	return c


func _origin() -> Vector2:
	return Vector2(_cx - ART * TX * 0.5, _base_y - ART * TX)


func _part(index: int, parent: Control) -> Control:
	var at := AtlasTexture.new()
	at.atlas = PARTS
	at.region = Rect2(index * CELL, 0.0, ART, ART)
	var r: TextureRect = RewardView._soft_rect(at, Color.WHITE, Rect2(_origin(), Vector2.ONE * ART * TX))
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(r)
	return r


func _reveal(at: float) -> Control:
	var c := _layer()
	_reveals.append([c, at])
	return c


func _text(parent: Control, s: String, baseline: float, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", HT.DEEP)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	var w: float = ceilf(_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	l.size = Vector2(w, _font.get_height(fs))
	l.position = Vector2(roundf(_cx - w * 0.5), roundf(baseline - _font.get_ascent(fs)))
	return l


func _build_text(collected: int, total: int) -> void:
	var head: Control = _reveal(NAME_AT)
	_text(head, Loc.t("YENİ EVCİL"), 132.0 if _phone else 148.0, 48 if _phone else 32, HT.ACCENT)
	name_label = _text(head, Loc.t(Pets.display_name(pet_key)), 196.0, 64 if _phone else 48, HT.TEXT)
	var info: Control = _reveal(DESC_AT)
	var fs: int = 48 if _phone else 32
	var line: float = 45.0 if _phone else 30.0
	var top: float = 750.0 if _phone else 800.0
	var body := Label.new()
	for w: float in ([1500.0] if _phone else [700.0, 860.0, 1100.0]):
		body.queue_free()
		body = _text(info, Loc.t(Pets.description(pet_key)), top, fs, HT.TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_constant_override("line_spacing", int(line - _font.get_height(fs)))
		body.size = Vector2(w, line)
		body.position.x = roundf(_cx - w * 0.5)
		if body.get_line_count() <= 5:
			break
	count_label = _text(info, Loc.t("Evciller %d / %d") % [collected, total], top + body.get_line_count() * line + 21.0, fs, HT.DIM)


func _build_buttons(cost: int, block_text: String) -> void:
	var holder: Control = _reveal(BUTTONS_AT)
	ok_button = EggButton.new()
	holder.add_child(ok_button)
	ok_button.setup(Loc.t("TAMAM"), true, 0, false, _phone)
	ok_button.add_to_group(&"gamepad_first_focus")
	again_button = EggButton.new()
	holder.add_child(again_button)
	again_button.setup(Loc.t(block_text) if block_text != "" else Loc.t("BİR DAHA"), false, cost, block_text != "", _phone)
	var gap: float = 180.0 if _phone else 160.0
	var y: float = 520.0 if _phone else 603.0
	ok_button.position = Vector2(_cx + gap, y)
	again_button.position = Vector2(_cx - gap - again_button.size.x, y)
	for b: Button in [ok_button, again_button]:
		var other: Button = again_button if b == ok_button and not again_button.disabled else ok_button
		var to_other: NodePath = b.get_path_to(other)
		var to_self: NodePath = b.get_path_to(b)
		b.focus_neighbor_left = to_other
		b.focus_neighbor_right = to_other
		b.focus_next = to_other
		b.focus_previous = to_other
		b.focus_neighbor_top = to_self
		b.focus_neighbor_bottom = to_self
	ok_button.pressed.connect(_leave.bind(closed))
	again_button.pressed.connect(_leave.bind(again_pressed))


func _leave(what: Signal) -> void:
	if _leaving or not _shown:
		return
	_leaving = true
	what.emit()


func _input(event: InputEvent) -> void:
	if _leaving or not visible:
		return
	if not _shown:
		var pressed: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventJoypadButton and event.pressed)
		if pressed:
			get_viewport().set_input_as_handled()
			skip()
		elif event is InputEventKey or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	var ours: bool = focused != null and _root.is_ancestor_of(focused)
	if event.is_action_pressed("ui_cancel") or (event.is_action_pressed("ui_accept") and not event.is_echo() and not ours):
		get_viewport().set_input_as_handled()
		_leave(closed)


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	_apply()


func _once(id: String, at: float) -> bool:
	if _t < at or _fired.has(id):
		return false
	_fired[id] = true
	return true


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	ChestOpenAnim._play_on_root(get_tree(), stream, volume_db, pitch)


func _apply() -> void:
	for i in KNOCKS.size():
		if _once("knock%d" % i, KNOCKS[i]):
			_play(ChestOpenAnim.SFX_KNOCK, -10.0, 1.4 + 0.15 * i)
			if i == KNOCKS.size() - 1:
				_add_piece(PLATE, Vector2(-150.0, -330.0), 0.7)
	if _once("burst", BURST_AT):
		_burst()
	if _once("land", LAND_AT):
		ChestOpenAnim.play_reward_chime(get_tree(), 1, false)
		_pet.play(_idle_clip())
		hatched.emit()
	var broken: bool = _t >= BURST_AT
	var heat: float = clampf((_t - RUMBLE_AT) / (BURST_AT - RUMBLE_AT), 0.0, 1.0)
	_light.modulate.a = clampf((_t - BURST_AT) / 0.12, 0.47, 1.0) if broken else 0.12 * clampf(_t - KNOCKS[0], 0.0, 1.0) + 0.35 * heat
	_nest_back.visible = broken
	_nest_front.visible = broken
	_egg.visible = not broken
	if not broken:
		_pose_egg(heat)
	_place_pet()
	_step_shards()
	for r: Array in _reveals:
		var layer: Control = r[0]
		var a: float = clampf((_t - float(r[1])) / FADE, 0.0, 1.0)
		layer.visible = a > 0.0
		layer.modulate.a = a
	if not _shown and _t >= DONE_AT:
		_shown = true


func _pose_egg(heat: float) -> void:
	var b: float = clampf(_t / 0.28, 0.0, 1.0) - 1.0
	_egg.scale = Vector2.ONE * lerpf(0.6, 1.0, 1.0 + 2.7 * b * b * b + 1.7 * b * b)
	_egg.modulate.a = clampf(_t / 0.18, 0.0, 1.0)
	_egg.position = _shake()
	for i in _cracks.size():
		var since: float = _t - float(KNOCKS[i])
		_cracks[i].visible = since >= 0.0
		_cracks[i].modulate.a = 1.0 if since < 0.12 or heat > 0.0 else 0.82
	_hole.visible = _t >= float(KNOCKS[-1])
	var z: float = _t - PEEK_AT
	var shut: bool = z < 0.05 or (z > 0.5 and z < 0.58)
	var look: float = -1.0 if z < 0.28 else (1.0 if z < 0.5 else 0.0)
	for i in _eyes.size():
		_eyes[i].visible = z >= 0.0
		_eyes[i].position = _origin() + Vector2(13.0 + 3.0 * i + look, 12.0 if shut else 11.0) * TX
		_eyes[i].size = Vector2(2.0, 1.0 if shut else 2.0) * TX
		_eyes[i].color = HT.EGG_EYE_SHUT if shut else HT.EGG_EYE


func _shake() -> Vector2:
	if _t >= RUMBLE_AT:
		return Vector2(-TX if int(_t * 30.0) % 2 == 0 else TX, 0.0)
	for at: float in KNOCKS:
		var z: float = _t - at
		if z < 0.0 or z >= 0.18:
			continue
		var x: float = 0.0
		for s: Array in KNOCK_SHAKE:
			if z >= float(s[0]):
				x = float(s[1])
		return Vector2(x, -1.0 if z < 0.06 else 0.0) * TX
	return Vector2.ZERO


func _place_pet() -> void:
	var z: float = _t - BURST_AT - 0.08
	_pet.visible = z >= 0.0
	if not _pet.visible:
		return
	var u: float = clampf(z / LEAP, 0.0, 1.0)
	var y: float = lerpf(_base_y - 8.0 * TX, _pet_rest, u) - sin(u * PI) * LEAP_ARC * (0.45 if _pet_floats else 1.0)
	var squash := Vector2.ONE
	var after: float = _t - LAND_AT
	if after >= 0.0 and _pet_floats:
		y += snappedf(sin(after * 2.4) * 7.0, 3.0)
	elif after >= 0.0 and after < 0.16:
		squash = Vector2(1.12, 0.86) if after < 0.08 else Vector2(0.96, 1.05)
	_pet.scale = squash * _pet_px * lerpf(0.7, 1.0, clampf(z / 0.14, 0.0, 1.0))
	_pet.position = (Vector2(_cx + TX, y) - _pet_feet * _pet.scale).round()


func _add_piece(part: Array, v: Vector2, life: float) -> void:
	_pieces.append({"src": part[0], "p": _origin() + (part[1] as Vector2) * TX, "v": v, "t0": _t, "life": life,
			"spin": randf_range(4.0, 8.0) * (1.0 if v.x >= 0.0 else -1.0)})


func _burst() -> void:
	_root.move_child(_shards, _pet.get_index())
	_play(ChestOpenAnim.SFX_KNOCK, -4.0, 0.95)
	_play(ChestOpenAnim.SFX_KNOCK, -9.0, 2.1)
	for part: Array in SHELLS:
		var dir: Vector2 = ((part[1] as Vector2) - Vector2(15.0, 17.0)).normalized()
		_add_piece(part, Vector2(dir.x * randf_range(420.0, 640.0), dir.y * randf_range(420.0, 620.0) - 260.0), randf_range(0.65, 0.9))
	for i in CRUMBS:
		var side: float = randf_range(-1.0, 1.0)
		_pieces.append({"col": HT.EGG_SHELL[i % HT.EGG_SHELL.size()], "p": _origin() + Vector2(15.0 + side * 9.0, randf_range(5.0, 15.0)) * TX,
				"v": Vector2(side * randf_range(280.0, 760.0), -randf_range(260.0, 820.0)), "t0": _t, "life": randf_range(0.5, 0.85),
				"px": TX if i % 3 else TX * 2.0})


func _step_shards() -> void:
	if _pieces.is_empty() and not _shards.visible:
		return
	_pieces = _pieces.filter(func(d: Dictionary) -> bool: return _t - float(d["t0"]) < float(d["life"]))
	_shards.visible = not _pieces.is_empty()
	_shards.queue_redraw()


func _draw_shards() -> void:
	for d: Dictionary in _pieces:
		var z: float = _t - float(d["t0"])
		var a: float = 1.0 - clampf((z / float(d["life"]) - 0.5) / 0.5, 0.0, 1.0)
		var pos: Vector2 = ((d["p"] as Vector2) + (d["v"] as Vector2) * z + Vector2(0.0, GRAVITY * 0.5 * z * z)).round()
		if not d.has("src"):
			var px: float = d["px"]
			_shards.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_shards.draw_rect(Rect2(pos - Vector2.ONE * px * 0.5, Vector2.ONE * px), Color(d["col"], a))
			continue
		var src: Rect2 = d["src"]
		_shards.draw_set_transform(pos, roundf(z * float(d["spin"])) * PI * 0.5, Vector2.ONE)
		_shards.draw_texture_rect_region(PARTS, Rect2(-src.size * TX * 0.5, src.size * TX), src, Color(1.0, 1.0, 1.0, a))
	_shards.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
