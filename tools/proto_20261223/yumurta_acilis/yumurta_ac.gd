extends Control

signal hatched
signal ready_to_close

const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const Pets := preload("res://scripts/pet_catalog.gd")
const RewardView := preload("res://scripts/chest_reward_view.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")
const Dugme := preload("res://tools/proto_20261223/yumurta_acilis/dugme.gd")
const SFX_KNOCK := preload("res://Sound FX Starter Pack Vol. 1/Motions and Impacts/Impact Redwood.wav")
const SFX_REWARD := preload("res://Sound FX Starter Pack Vol. 1/Hollywood/Reward.wav")
const PARCA := "res://tools/proto_20261223/yumurta_acilis/parca/"

const TX := 8.0
const ART := 30.0
const BASE_Y := 736.0
const LIGHT := Color("#f2c65e")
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
const BTN_AT := LAND_AT + 0.28
const FADE := 0.18
const GRAVITY := 1500.0
const FLOATERS := ["cin", "balon", "hayalet"]
const DESC_W := 700.0

static var _tex: Dictionary = {}

var _cx: float = 960.0
var _t: float = 0.0
var _key: String = ""
var _light: Control
var _egg: Control
var _nest_back: TextureRect
var _nest_front: TextureRect
var _cracks: Array[TextureRect] = []
var _hole: TextureRect
var _eyes: Control
var _pet: AnimatedSprite2D
var _pet_feet: Vector2
var _pet_px: float = 6.0
var _shards: Control
var _pieces: Array[Dictionary] = []
var _reveals: Array = []
var _fired: Dictionary = {}
var _font: Font


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(PARCA + n + ".png")))
	return _tex[n]


func setup(key: String, collected: int, total: int, can_again: bool, again_text: String, cost: int) -> void:
	_key = key
	theme = UIKit.theme()
	_font = theme.default_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cx = roundf(get_viewport().get_visible_rect().size.x * 0.5)
	BgBlur.add_to(self, BgBlur.GAME_LOD)
	var dim := ColorRect.new()
	dim.color = Color(HT.DEEP, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(RewardView.radial(HT.DEEP, 0.9, Vector2(_cx, 560.0), 300.0))
	_light = _layer()
	_light.add_child(RewardView._soft_rect(RewardView._cone(), Color(LIGHT, 0.34), Rect2(_cx - 240.0, 214.0, 480.0, 420.0)))
	_light.add_child(RewardView.radial(LIGHT, 0.30, Vector2(_cx, 500.0), 270.0))
	_nest_back = _part("yuva_arka", self)
	_build_pet()
	_nest_front = _part("yuva_on", self)
	_egg = _layer()
	_egg.pivot_offset = Vector2(_cx, BASE_Y)
	_part("yumurta", _egg)
	for i in 3:
		_cracks.append(_part("catlak%d" % (i + 1), _egg))
	_hole = _part("delik", _egg)
	_eyes = Control.new()
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_egg.add_child(_eyes)
	for i in 2:
		var e := ColorRect.new()
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eyes.add_child(e)
	_shards = _layer()
	_shards.draw.connect(_draw_shards)
	_build_text(collected, total)
	_build_buttons(can_again, again_text, cost)
	_apply()


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(c)
	return c


func _origin() -> Vector2:
	return Vector2(_cx - ART * TX * 0.5, BASE_Y - ART * TX)


func _part(n: String, parent: Control) -> TextureRect:
	var r: TextureRect = RewardView._soft_rect(tex(n), Color.WHITE, Rect2(_origin(), Vector2.ONE * ART * TX))
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(r)
	return r


func _anim(options: Array) -> StringName:
	for a: String in options:
		if _pet.sprite_frames.has_animation(a):
			return StringName(a)
	return Pets.FRAMES[_key][1]


func _build_pet() -> void:
	_pet = AnimatedSprite2D.new()
	_pet.sprite_frames = Pets.frames(_key)
	_pet.centered = false
	_pet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_pet)
	var idle: StringName = Pets.FRAMES[_key][1]
	var used: Rect2i = _pet.sprite_frames.get_frame_texture(idle, 0).get_image().get_used_rect()
	_pet_px = clampf(floorf(208.0 / maxf(used.size.y, used.size.x)), 5.0, 8.0)
	_pet_feet = Vector2(used.position.x + used.size.x * 0.5, used.end.y)
	_pet.play(_anim(["fly_side", "hop_down", "walk_down", "walk", "idle"]))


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


func _reveal(at: float) -> Control:
	var c := _layer()
	_reveals.append([c, at])
	return c


func _build_text(collected: int, total: int) -> void:
	var head := _reveal(NAME_AT)
	_text(head, Loc.t("YENİ EVCİL"), 148.0, 32, HT.ACCENT)
	_text(head, Pets.display_name(_key), 196.0, 48, HT.TEXT)
	var d := _reveal(DESC_AT)
	var body: String = Pets.description(_key)
	var l: Label = _text(d, body, 800.0, 32, HT.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", int(30.0 - _font.get_height(32)))
	l.size = Vector2(DESC_W, 30.0)
	l.position.x = roundf(_cx - DESC_W * 0.5)
	var lines: int = l.get_line_count()
	_text(d, Loc.t("Evciller %d / %d") % [collected, total], 800.0 + lines * 30.0 + 21.0, 32, HT.DIM)


func _build_buttons(can_again: bool, again_text: String, cost: int) -> void:
	var h := _reveal(BTN_AT)
	var ok := Dugme.new()
	h.add_child(ok)
	ok.setup(Loc.t("TAMAM"), true, 0, false, false)
	var again := Dugme.new()
	h.add_child(again)
	again.setup(Loc.t(again_text), false, cost, not can_again, false)
	ok.position = Vector2(_cx + 160.0, 603.0)
	again.position = Vector2(_cx - 160.0 - again.size.x, 603.0)


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	_apply()


func _once(id: String, at: float) -> bool:
	if _t < at or _fired.has(id):
		return false
	_fired[id] = true
	return true


func _play(stream: AudioStream, db: float, pitch: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()


func _knock_offset() -> Vector2:
	if _t >= RUMBLE_AT and _t < BURST_AT:
		return Vector2(-1.0 if int(_t * 30.0) % 2 == 0 else 1.0, 0.0) * TX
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


func _apply() -> void:
	for i in KNOCKS.size():
		if _once("k%d" % i, KNOCKS[i]):
			_play(SFX_KNOCK, -10.0, 1.4 + 0.15 * i)
			if i == 2:
				_drop_plate()
	if _once("burst", BURST_AT):
		_burst()
	if _once("land", LAND_AT):
		_play(SFX_REWARD, -7.0, 0.98)
		_pet.play(Pets.FRAMES[_key][1] if _key != "ayi" else &"otur")
		hatched.emit()
	if _once("done", BTN_AT + FADE):
		ready_to_close.emit()
	var broken: bool = _t >= BURST_AT
	var heat: float = clampf((_t - RUMBLE_AT) / (BURST_AT - RUMBLE_AT), 0.0, 1.0)
	_light.modulate.a = clampf((_t - BURST_AT) / 0.12, 0.0, 1.0) if broken else (0.12 * clampf((_t - KNOCKS[0]) / 1.0, 0.0, 1.0) + 0.35 * heat)
	_egg.visible = not broken
	_nest_back.visible = broken
	_nest_front.visible = broken
	var pin: float = clampf(_t / 0.28, 0.0, 1.0)
	var b: float = pin - 1.0
	_egg.scale = Vector2.ONE * lerpf(0.6, 1.0, 1.0 + 2.7 * b * b * b + 1.7 * b * b)
	_egg.modulate.a = clampf(_t / 0.18, 0.0, 1.0)
	_egg.position = _knock_offset()
	for i in 3:
		_cracks[i].visible = _t >= KNOCKS[i]
		var since: float = _t - KNOCKS[i]
		_cracks[i].modulate.a = 1.0 if since < 0.12 or heat > 0.0 else 0.82
	_hole.visible = _t >= KNOCKS[2]
	_eyes.visible = _t >= PEEK_AT
	_pose_eyes()
	_place_pet()
	_step_shards()
	for r: Array in _reveals:
		var a: float = clampf((_t - float(r[1])) / FADE, 0.0, 1.0)
		(r[0] as Control).visible = a > 0.0
		(r[0] as Control).modulate.a = a


func _pose_eyes() -> void:
	var z: float = _t - PEEK_AT
	var shut: bool = z < 0.05 or (z > 0.5 and z < 0.58)
	var look: float = -1.0 if z < 0.28 else (1.0 if z < 0.5 else 0.0)
	for i in 2:
		var e: ColorRect = _eyes.get_child(i)
		e.position = _origin() + Vector2(13.0 + 3.0 * i + look, 12.0 if shut else 11.0) * TX
		e.size = Vector2(2.0, 1.0 if shut else 2.0) * TX
		e.color = Color("#8c7a4a") if shut else Color("#fff4c8")


func _place_pet() -> void:
	var z: float = _t - BURST_AT - 0.08
	_pet.visible = z >= 0.0
	if not _pet.visible:
		return
	var u: float = clampf(z / LEAP, 0.0, 1.0)
	var float_pet: bool = FLOATERS.has(_key)
	var rest: float = 560.0 if float_pet else BASE_Y - 9.5 * TX
	var y: float = lerpf(BASE_Y - 8.0 * TX, rest, u) - sin(u * PI) * (LEAP_ARC * (0.45 if float_pet else 1.0))
	var sq := Vector2.ONE
	var after: float = _t - LAND_AT
	if after >= 0.0:
		if float_pet:
			y += snappedf(sin(after * 2.4) * 7.0, 3.0)
		elif after < 0.16:
			sq = Vector2(1.12, 0.86) if after < 0.08 else Vector2(0.96, 1.05)
	_pet.scale = Vector2.ONE * _pet_px * sq * lerpf(0.7, 1.0, clampf(z / 0.14, 0.0, 1.0))
	_pet.position = (Vector2(_cx + 8.0, y) - _pet_feet * _pet.scale).round()


func _add_piece(n: String, center: Vector2, v: Vector2, life: float) -> void:
	_pieces.append({"tex": tex(n), "p": _origin() + center * TX, "v": v, "t0": _t, "life": life, "rot": 0.0, "spin": randf_range(4.0, 8.0) * signf(v.x + 0.01), "px": TX})


func _drop_plate() -> void:
	_add_piece("kabuk_plaka", Vector2(15.5, 12.5), Vector2(-150.0, -330.0), 0.7)


func _burst() -> void:
	move_child(_shards, _pet.get_index())
	_play(SFX_KNOCK, -4.0, 0.95)
	_play(SFX_KNOCK, -9.0, 2.1)
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(PARCA + "kabuk.json"))
	for d: Dictionary in list:
		if d["ad"] == "kabuk_plaka":
			continue
		var c := Vector2(d["x"], d["y"])
		var dir: Vector2 = (c - Vector2(15.0, 17.0)).normalized()
		_add_piece(d["ad"], c, Vector2(dir.x * randf_range(420.0, 640.0), dir.y * randf_range(420.0, 620.0) - 260.0), randf_range(0.65, 0.9))
	var cols := [Color("#dcd335"), Color("#98a52c"), Color("#5b6c1b"), Color("#788b26")]
	for i in 26:
		var side: float = randf_range(-1.0, 1.0)
		_pieces.append({"tex": null, "col": cols[i % 4], "p": _origin() + Vector2(15.0 + side * 9.0, randf_range(5.0, 15.0)) * TX,
				"v": Vector2(side * randf_range(280.0, 760.0), -randf_range(260.0, 820.0)), "t0": _t, "life": randf_range(0.5, 0.85),
				"rot": 0.0, "spin": 0.0, "px": 8.0 if i % 3 else 16.0})


func _step_shards() -> void:
	_pieces = _pieces.filter(func(d: Dictionary) -> bool: return _t - float(d["t0"]) < float(d["life"]))
	_shards.queue_redraw()


func _draw_shards() -> void:
	for d: Dictionary in _pieces:
		var z: float = _t - float(d["t0"])
		var u: float = z / float(d["life"])
		var a: float = 1.0 - clampf((u - 0.5) / 0.5, 0.0, 1.0)
		var pos: Vector2 = (d["p"] as Vector2) + (d["v"] as Vector2) * z + Vector2(0.0, GRAVITY * 0.5 * z * z)
		if d["tex"] == null:
			_shards.draw_rect(Rect2((pos - Vector2.ONE * float(d["px"]) * 0.5).round(), Vector2.ONE * float(d["px"])), Color(d["col"], a))
			continue
		var tx: Texture2D = d["tex"]
		var turn: float = roundf(z * float(d["spin"])) * PI * 0.5
		_shards.draw_set_transform(pos.round(), turn, Vector2.ONE)
		_shards.draw_texture_rect(tx, Rect2(-tx.get_size() * TX * 0.5, tx.get_size() * TX), false, Color(1, 1, 1, a))
	_shards.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
