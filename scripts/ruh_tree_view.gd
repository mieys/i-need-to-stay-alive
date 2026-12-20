extends Control


const MU := preload("res://scripts/meta_upgrades.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const StatIconRef := preload("res://scripts/stat_icon.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const PixelBox := preload("res://scripts/pixel_box.gd")
const PortraitFace := preload("res://scripts/portrait_face.gd")
const TIP_W := 480.0
const SOUL_TEX := "res://assets/ui/ruh_kiymigi/ruh_kiymigi.png"
const FONT_PATH := "res://assets/fonts/m5x7.ttf"

signal node_selected(id: String)
signal node_activated(id: String)
signal node_refund_requested(id: String)
signal char_changed(char_id: int)

const UX := 80.0
const UY := 85.0
const PADX := 48.0
const BASE_W := PADX * 2.0 + 14.0 * UX
const BASE_H := 744.0
const ROW0 := 602.0
const FACE_N := 18
const PICK_CELL := 72.0
const PICK_COLS := 8
const RIM := 3.0
const SIZES := {"stat": Vector2(60, 60), "notable": Vector2(68, 68), "fork": Vector2(72, 80), "key": Vector2(96, 96), "root": Vector2(96, 96)}

var selected: String = ""
var refund_hint: bool = true
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _buttons: Dictionary = {}
var _font: Font = null
var _time: float = 0.0
var _any_pulse: bool = false
var _tip: Control = null
var _tip_owner: Button = null
var _picker: Control = null
var _pick_name: Label = null
static var _tex_cache: Dictionary = {}


static func branch_color(b: String) -> Color:
	match b:
		"talih":
			return HT.PRICE
		"can":
			return HT.GOOD
		"kalkan":
			return HT.STAT_TAKEN
		"saldiri":
			return HT.STAT_DEALT
		"kopru":
			return HT.LEVEL_TIER_EDGE[2]
	return HT.SOUL


static func icon_texture(icon: String) -> Texture2D:
	if _tex_cache.has(icon):
		return _tex_cache[icon]
	var path: String = SOUL_TEX
	if icon != "soul":
		var f: String = str(StatIconRef.ICON_PATHS.get(icon, ""))
		path = StatIconRef.ICON_DIR + f if f != "" else ""
	var tex: Texture2D = load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
	_tex_cache[icon] = tex
	return tex


static func node_colors(id: String) -> Array:
	var n: Dictionary = MU.node(id)
	var bc: Color = branch_color(str(n.get("branch", "")))
	var st: String = MU.state(id)
	var own: bool = MU.rank(id) > 0
	var ol: Color = HT.OUTLINE
	var rim: Color = HT.MARK
	var fill: Color = HT.INSET
	var mod := Color(0.62, 0.58, 0.52, 0.42)
	match st:
		"root":
			rim = HT.SOUL
			mod = Color.WHITE
		"max":
			rim = HT.ACCENT
			ol = HT.ACCENT_DK
			mod = Color.WHITE
		"excl":
			rim = HT.STRIPE
			mod = Color(1, 1, 1, 0.16)
		"can":
			rim = bc if own else HT.RIM_HI
			mod = Color.WHITE if own else Color(1, 1, 1, 0.92)
		"poor":
			rim = bc if own else HT.RIM_HI
			mod = Color.WHITE if own else Color(0.85, 0.82, 0.78, 0.6)
	if own or st == "max":
		fill = HT.INSET.lerp(bc, 0.18)
	return [ol, rim, fill, mod]


static func stairs(pts: PackedVector2Array, p: float = 3.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var d: Vector2 = b - a
		_push(out, a)
		if is_zero_approx(d.x) or is_zero_approx(d.y):
			continue
		var n: int = maxi(1, int(round(maxf(absf(d.x), absf(d.y)) / p)))
		for k in n:
			var x1: float = a.x + d.x * float(k + 1) / float(n)
			var y0: float = a.y + d.y * float(k) / float(n)
			var y1: float = a.y + d.y * float(k + 1) / float(n)
			_push(out, Vector2(round(x1), round(y0)))
			if k < n - 1:
				_push(out, Vector2(round(x1), round(y1)))
	return out


static func _push(out: PackedVector2Array, v: Vector2) -> void:
	if out.size() > 0 and out[out.size() - 1].is_equal_approx(v):
		return
	out.append(v)


static func shape_points(kind: String, w: float, h: float, o: float) -> PackedVector2Array:
	if kind == "key":
		o *= 1.42
	var x0: float = o
	var y0: float = o
	var x1: float = w - o
	var y1: float = h - o
	var cx: float = w * 0.5
	var cy: float = h * 0.5
	var mn: float = minf(x1 - x0, y1 - y0)
	match kind:
		"stat":
			var c: float = round(mn * 0.16 / 3.0) * 3.0
			return PackedVector2Array([Vector2(x0 + c, y0), Vector2(x1 - c, y0), Vector2(x1, y0 + c), Vector2(x1, y1 - c),
				Vector2(x1 - c, y1), Vector2(x0 + c, y1), Vector2(x0, y1 - c), Vector2(x0, y0 + c)])
		"notable", "root":
			var c2: float = round(mn * 0.3 / 3.0) * 3.0
			return PackedVector2Array([Vector2(x0 + c2, y0), Vector2(x1 - c2, y0), Vector2(x1, y0 + c2), Vector2(x1, y1 - c2),
				Vector2(x1 - c2, y1), Vector2(x0 + c2, y1), Vector2(x0, y1 - c2), Vector2(x0, y0 + c2)])
		"fork":
			var t: float = round((y1 - y0) * 0.24)
			return PackedVector2Array([Vector2(cx, y0), Vector2(x1, y0 + t), Vector2(x1, y1 - t), Vector2(cx, y1), Vector2(x0, y1 - t), Vector2(x0, y0 + t)])
	return PackedVector2Array([Vector2(cx, y0), Vector2(x1, cy), Vector2(cx, y1), Vector2(x0, cy)])


static func _offset(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(v + by)
	return out


static func draw_face(ci: CanvasItem, char_id: int, box: Rect2, frame: Color) -> void:
	var px: float = maxf(1.0, floorf(minf(box.size.x, box.size.y) / float(FACE_N)))
	var side: float = px * float(FACE_N)
	var r := Rect2((box.position + (box.size - Vector2(side, side)) * 0.5).round(), Vector2(side, side))
	ci.draw_rect(r.grow(px), frame)
	var bg: Texture2D = PortraitFace.background(char_id, FACE_N)
	if bg != null:
		ci.draw_texture_rect(bg, r, false)
	else:
		ci.draw_rect(r, HT.INSET)
	var face: Texture2D = PortraitFace.face(char_id, FACE_N)
	if face != null:
		ci.draw_texture_rect(face, r, false)


# Kok dugumundeki portre: kare yuzu cercevenin ic sekliyle (yuvarlak koseli) kirpar, koselere tasmaz.
static func _draw_rounded_face(ci: CanvasItem, char_id: int, box: Rect2, outline: Color) -> void:
	var m: float = minf(box.size.x, box.size.y)
	var px: float = maxf(1.0, floorf((m - RIM * 2.0 - 6.0) / float(FACE_N)))
	var side: float = px * float(FACE_N)
	var r := Rect2((box.position + (box.size - Vector2(side, side)) * 0.5).round(), Vector2(side, side))
	var o: float = r.position.x - box.position.x
	ci.draw_colored_polygon(_offset(stairs(shape_points("stat", box.size.x, box.size.y, o - RIM)), box.position), outline)
	var pts: PackedVector2Array = _offset(stairs(shape_points("stat", box.size.x, box.size.y, o)), box.position)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((p - r.position) / r.size)
	var bg: Texture2D = PortraitFace.background(char_id, FACE_N)
	if bg != null:
		ci.draw_colored_polygon(pts, Color.WHITE, uvs, bg)
	else:
		ci.draw_colored_polygon(pts, HT.INSET)
	var face: Texture2D = PortraitFace.face(char_id, FACE_N)
	if face != null:
		ci.draw_colored_polygon(pts, Color.WHITE, uvs, face)


static func draw_node_shape(ci: CanvasItem, id: String, box: Rect2, glow: float = 0.0, ring: bool = false, hover: bool = false, face_char: int = 0) -> void:
	var n: Dictionary = MU.node(id)
	var kind: String = str(n.get("kind", "stat"))
	var w: float = box.size.x
	var h: float = box.size.y
	var cols: Array = node_colors(id)
	var rim: Color = cols[1]
	if hover:
		rim = rim.lightened(0.2)
	# Karakter portresi kare: sekizgen yerine yetenek ikonlarindaki hafif yuvarlak koseli cerceve.
	var shape: String = "stat" if kind == "root" and face_char > 0 else kind
	if glow > 0.0:
		var g: Color = rim
		g.a = glow
		ci.draw_colored_polygon(_offset(stairs(shape_points(shape, w + 12.0, h + 12.0, 0.0)), box.position - Vector2(6, 6)), g)
	if ring:
		ci.draw_colored_polygon(_offset(stairs(shape_points(shape, w + 8.0, h + 8.0, 0.0)), box.position - Vector2(4, 4)), HT.ACCENT)
	ci.draw_colored_polygon(_offset(stairs(shape_points(shape, w, h, 0.0)), box.position), cols[0])
	ci.draw_colored_polygon(_offset(stairs(shape_points(shape, w, h, RIM)), box.position), rim)
	ci.draw_colored_polygon(_offset(stairs(shape_points(shape, w, h, RIM * 2.0)), box.position), cols[2])
	if kind == "root" and face_char > 0:
		_draw_rounded_face(ci, face_char, box, cols[0])
		return
	var tex: Texture2D = icon_texture(str(n.get("icon", "")))
	if tex != null:
		var base: float = 64.0 if kind == "root" else 48.0
		var isz: float = base * minf(w / float((SIZES[kind] as Vector2).x), 1.0) if SIZES.has(kind) else base
		isz = minf(isz, minf(w, h) * (0.5 if kind == "key" else 0.8))
		if kind == "key":
			isz = maxf(isz, minf(w, h) * 0.5)
		ci.draw_texture_rect(tex, Rect2(box.position + (box.size - Vector2(isz, isz)) * 0.5, Vector2(isz, isz)), false, cols[3])
	if MU.state(id) == "excl":
		var m: float = minf(w, h) * 0.26
		ci.draw_line(box.position + Vector2(m, m), box.position + Vector2(w - m, h - m), HT.BAD, 4.0)


class NodeButton extends Button:
	var nid: String = ""
	var view: Control = null
	var hovered_now: bool = false

	func _draw() -> void:
		var v = view
		if v != null:
			v._draw_button(self)


func _draw_button(b: Button) -> void:
	var nid: String = str(b.get("nid"))
	var st: String = MU.state(nid)
	var glow: float = 0.0
	if MU.rank(nid) > 0 or st == "max" or st == "root":
		glow = 0.22
	elif st == "can":
		glow = 0.10 + 0.10 * sin(_time * 2.6)
	draw_node_shape(b, nid, Rect2(Vector2.ZERO, b.size), glow, selected == nid, bool(b.get("hovered_now")), MU.current_char() if nid == "root" else 0)
	var mx: int = MU.max_rank(nid)
	if mx > 1:
		var r: int = MU.rank(nid)
		var pw: float = 6.0
		var gap: float = 3.0
		var total: float = float(mx) * pw + float(mx - 1) * gap
		var x: float = round((b.size.x - total) * 0.5)
		var y: float = b.size.y + 5.0
		var bc: Color = HT.ACCENT if r >= mx else branch_color(str(MU.node(nid).get("branch", "")))
		for i in mx:
			b.draw_rect(Rect2(x - 2.0, y - 2.0, pw + 4.0, pw + 4.0), HT.OUTLINE)
			b.draw_rect(Rect2(x, y, pw, pw), bc if i < r else HT.MARK)
			x += pw + gap


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(0, 360)


func _ready() -> void:
	_font = load(FONT_PATH) as Font if ResourceLoader.exists(FONT_PATH) else get_theme_default_font()
	_build_buttons()
	resized.connect(_layout)
	_layout()


func _build_buttons() -> void:
	for b: Button in _buttons.values():
		remove_child(b)
		b.queue_free()
	_buttons.clear()
	_any_pulse = false
	for n: Dictionary in MU.nodes():
		var id: String = str(n["id"])
		var b := NodeButton.new()
		b.nid = id
		b.view = self
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for sname: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
		b.set_meta("sid", "node:" + id)
		b.pressed.connect(_on_pressed.bind(id))
		b.focus_entered.connect(_on_focus.bind(id))
		b.focus_exited.connect(_hide_tip.bind(b))
		b.gui_input.connect(_on_button_input.bind(b))
		b.mouse_entered.connect(func() -> void:
			b.hovered_now = true
			b.queue_redraw()
			_show_tip(b))
		b.mouse_exited.connect(func() -> void:
			b.hovered_now = false
			b.queue_redraw()
			_hide_tip(b))
		add_child(b)
		_buttons[id] = b
		if MU.state(id) == "can" and MU.rank(id) == 0:
			_any_pulse = true
	set_process(_any_pulse)


func button(id: String) -> Button:
	return _buttons.get(id)


func buttons() -> Array:
	return _buttons.values()


func _process(delta: float) -> void:
	_time += delta
	for id: String in _buttons:
		if MU.state(id) == "can" and MU.rank(id) == 0:
			(_buttons[id] as Button).queue_redraw()


func _pos(x: float, y: float) -> Vector2:
	return _origin + Vector2(PADX + (x - 1.0) * UX, ROW0 - y * UY) * _scale


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_scale = minf(1.0, minf(size.x / BASE_W, size.y / BASE_H))
	_origin = ((size - Vector2(BASE_W, BASE_H) * _scale) * 0.5).floor()
	for id: String in _buttons:
		var n: Dictionary = MU.node(id)
		var sz: Vector2 = (SIZES.get(str(n["kind"]), Vector2(60, 60)) as Vector2) * _scale
		sz = sz.round()
		var b: Button = _buttons[id]
		b.size = sz
		b.position = (_pos(float(n["x"]), float(n["y"])) - sz * 0.5).round()
	_place_picker()
	queue_redraw()


func select(id: String) -> void:
	if selected == id:
		return
	selected = id
	for b: Button in _buttons.values():
		b.queue_redraw()
	node_selected.emit(id)


func _on_pressed(id: String) -> void:
	if id == "root":
		toggle_picker()
		return
	if selected == id:
		node_activated.emit(id)
	else:
		select(id)


func _on_button_input(event: InputEvent, b: Button) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_RIGHT or not mb.pressed:
		return
	b.accept_event()
	var id: String = str(b.get("nid"))
	select(id)
	node_refund_requested.emit(id)


func _on_focus(id: String) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		select(id)
		_show_tip(_buttons.get(id))


func _show_tip(b: Button) -> void:
	if b == null or not is_instance_valid(b) or not b.is_visible_in_tree():
		return
	if _tip != null and is_instance_valid(_tip) and _tip_owner == b:
		return
	_free_tip()
	var nid: String = str(b.get("nid"))
	var n: Dictionary = MU.node(nid)
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(TIP_W, 0)
	var sb := PixelBox.new()
	sb.bg_color = HT.WIN_PANEL
	sb.border_color = HT.RIM
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin(SIDE_LEFT, 18)
	sb.set_content_margin(SIDE_RIGHT, 18)
	sb.set_content_margin(SIDE_TOP, 12)
	sb.set_content_margin(SIDE_BOTTOM, 15)
	_tip.add_theme_stylebox_override("panel", sb)
	_tip.top_level = true
	_tip.z_index = 100
	_tip_owner = b
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	_tip.add_child(col)
	var title: Label = HudTooltip.make_label(Loc.t(str(n.get("name", ""))), UIKit.FS_BODY, branch_color(str(n.get("branch", ""))))
	col.add_child(title)
	var desc_t: String = Loc.t(str(n.get("desc", "")))
	if desc_t != "":
		col.add_child(HudTooltip.make_divider())
		var desc: Label = HudTooltip.make_label(desc_t, UIKit.FS_BODY, HT.TEXT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(desc)
	var lines: Array = tip_lines(nid)
	if not lines.is_empty():
		col.add_child(HudTooltip.make_divider())
		for l: Array in lines:
			col.add_child(_tip_line(str(l[0]), str(l[1])))
	if MU.state(nid) == "gate":
		col.add_child(HudTooltip.make_divider())
		col.add_child(_tip_line("down", Loc.t("Açmak için bu dalın alt sıralarına %d puan harca (şu an %d).") % [MU.gate_req(nid), MU.gate_spent(nid)]))
	if refund_hint and nid != "root" and MU.rank(nid) > 0:
		var hint: String = Loc.t("Sağ tık: geri al") if MU.can_refund(nid) else Loc.t("Geri almak için önce ona bağlı düğümleri geri al")
		col.add_child(HudTooltip.make_divider())
		col.add_child(_tip_line("note", hint))
	add_child(_tip)
	HudTooltip.place_above(_tip, b)
	var tip: Control = _tip
	tip.minimum_size_changed.connect(func() -> void: HudTooltip.place_above(tip, b), CONNECT_DEFERRED)


static func tip_lines(id: String) -> Array:
	var n: Dictionary = MU.node(id)
	var out: Array = []
	if n.has("stat"):
		var stat: String = str(n["stat"])
		var sname: String = Loc.t(str(MU.def(stat).get("name", "")))
		var per: float = float(n.get("per", 0.0))
		var mx: int = MU.max_rank(id)
		if mx > 1:
			var r: int = MU.rank(id)
			var each: String = Loc.pct(MU.format_value(stat, per))
			if MU.stat_uneven(id):
				var parts: PackedStringArray = []
				for i in mx:
					parts.append(Loc.pct(MU.format_value(stat, MU.stat_at(id, i + 1) - MU.stat_at(id, i))))
				each = " / ".join(parts)
			out.append(["up", Loc.t("Her geliştirme: %s %s") % [each, sname]])
			var now: String = Loc.pct(MU.format_value(stat, MU.stat_at(id, r))) if r > 0 else Loc.t("yok")
			out.append(["note", Loc.t("Tamamı %s (%d geliştirme) · sende %s") % [Loc.pct(MU.format_value(stat, MU.stat_at(id, mx))), mx, now]])
		else:
			out.append(["up", "%s %s" % [Loc.pct(MU.format_value(stat, MU.stat_at(id, 1))), sname]])
	else:
		out.append_array(MU.line_texts(id))
	var ex: String = str(n.get("ex", ""))
	if ex != "":
		out.append(["note", Loc.t("Ya bu ya %s: birini alınca öteki kapanır.") % Loc.t(str(MU.node(ex).get("name", "")))])
	return out


func _tip_line(kind: String, text: String) -> Control:
	var col: Color = HT.GOOD if kind == "up" else (HT.BAD if kind == "down" else HT.DIM)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 9)
	var mk := ColorRect.new()
	mk.color = col
	mk.custom_minimum_size = Vector2(9, 9)
	mk.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_top", 12)
	pad.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pad.add_child(mk)
	h.add_child(pad)
	var l: Label = HudTooltip.make_label(text, UIKit.FS_BODY, col if kind != "note" else HT.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _hide_tip(b: Button) -> void:
	if _tip_owner == b:
		_free_tip()


func _free_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null
	_tip_owner = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_free_tip()
		close_picker()


func picker() -> Control:
	return _picker if _picker != null and is_instance_valid(_picker) else null


func toggle_picker() -> void:
	if picker() != null:
		close_picker()
	else:
		open_picker()


func close_picker() -> void:
	if picker() != null:
		_picker.queue_free()
	_picker = null
	_pick_name = null


func open_picker() -> void:
	close_picker()
	_free_tip()
	var chars: Array = MU.owned_chars()
	var cur: int = MU.current_char()
	var panel := PanelContainer.new()
	panel.name = "CharPicker"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := PixelBox.new()
	sb.bg_color = HT.WIN_PANEL
	sb.border_color = HT.RIM
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.z_index = 50
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	var grid := GridContainer.new()
	grid.columns = clampi(chars.size(), 1, PICK_COLS)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	_pick_name = HudTooltip.make_label(str(Characters.get_def(cur).get("name", "")), UIKit.FS_BODY, HT.SOUL)
	_pick_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_pick_name)
	var focus_b: Button = null
	for cid: int in chars:
		var b := PickButton.new()
		b.cid = cid
		b.current = cid == cur
		b.custom_minimum_size = Vector2(PICK_CELL, PICK_CELL)
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for sname: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
		b.set_meta("sid", "pick:%d" % cid)
		var nm: String = str(Characters.get_def(cid).get("name", ""))
		b.mouse_entered.connect(_pick_hover.bind(nm))
		b.focus_entered.connect(_pick_hover.bind(nm))
		b.pressed.connect(pick_char.bind(cid))
		grid.add_child(b)
		if b.current:
			focus_b = b
	add_child(panel)
	_picker = panel
	_place_picker()
	if focus_b != null:
		focus_b.grab_focus.call_deferred()


func _pick_hover(nm: String) -> void:
	if _pick_name != null and is_instance_valid(_pick_name):
		_pick_name.text = nm


func _place_picker() -> void:
	var p: Control = picker()
	var rb: Button = _buttons.get("root")
	if p == null or rb == null:
		return
	p.reset_size()
	var sz: Vector2 = p.get_combined_minimum_size()
	var x: float = rb.position.x + rb.size.x * 0.5 - sz.x * 0.5
	x = clampf(x, 0.0, maxf(0.0, size.x - sz.x))
	var y: float = rb.position.y - sz.y - 12.0
	p.position = Vector2(x, y).round()


func pick_char(char_id: int) -> void:
	close_picker()
	if char_id == MU.current_char():
		return
	MU.set_view_char(char_id)
	_free_tip()
	selected = "root"
	_build_buttons()
	_layout()
	var rb: Button = _buttons.get("root")
	if rb != null and rb.is_visible_in_tree():
		rb.grab_focus()
	char_changed.emit(char_id)


func _input(event: InputEvent) -> void:
	if picker() == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		var gp: Vector2 = mb.position
		var rb: Button = _buttons.get("root")
		if not _picker.get_global_rect().has_point(gp) and not (rb != null and rb.get_global_rect().has_point(gp)):
			close_picker()
	elif event.is_action_pressed("ui_cancel"):
		close_picker()
		get_viewport().set_input_as_handled()
		var rb2: Button = _buttons.get("root")
		if rb2 != null:
			rb2.grab_focus()


class PickButton extends Button:
	var cid: int = 0
	var current: bool = false

	func _draw() -> void:
		var hov: bool = is_hovered() or has_focus()
		var rim: Color = HT.ACCENT if current else (HT.RIM_HI if hov else HT.MARK)
		draw_rect(Rect2(Vector2.ZERO, size), HT.OUTLINE)
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), rim)
		var RT = load("res://scripts/ruh_tree_view.gd")
		var inner := Rect2(Vector2(9, 9), size - Vector2(18, 18))
		RT.draw_face(self, cid, inner, HT.OUTLINE)
		if not hov and not current:
			draw_rect(inner, Color(0, 0, 0, 0.3))

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
			queue_redraw()


func tip_panel() -> Control:
	return _tip if _tip != null and is_instance_valid(_tip) else null


func _draw() -> void:
	var s: float = _scale
	for b: String in ["talih", "can", "kalkan", "saldiri"]:
		var cx: float = float(MU.BRANCHES[b]["x"])
		_draw_soft_lane(_pos(cx - 1.75, 6.95), _pos(cx + 1.75, 0.45), branch_color(b), 46.0 * s)
	for l: Array in MU.links():
		_draw_link(str(l[0]), str(l[1]), s)
	if _font != null:
		var fs: int = 32 if s >= 0.75 else 16
		for b2: String in ["talih", "can", "kalkan", "saldiri"]:
			var cx2: float = float(MU.BRANCHES[b2]["x"])
			var name_t: String = Loc.t(str(MU.BRANCHES[b2]["name"]))
			var p: Vector2 = _pos(cx2, 0.0)
			p.y = _origin.y + 28.0 * s
			_text(name_t, p, fs, branch_color(b2), true)
			var or_t: String = Loc.t("ya da")
			var ofs: int = 24 if s >= 0.75 else 16
			_text(or_t, _pos(cx2, 4.0), ofs, Color(HT.DIM, 0.55), false)
			_text(or_t, _pos(cx2, 6.0) + Vector2(0, 30.0 * s), ofs, Color(HT.DIM, 0.55), false)
		var rn: Dictionary = MU.node("root")
		var rc: Vector2 = _pos(float(rn["x"]), float(rn["y"]))
		_text(str(rn.get("name", "")), rc + Vector2(0, (float(SIZES["root"].y) * 0.5 + 22.0) * s), fs, HT.SOUL, true)


func _draw_soft_lane(tl: Vector2, br: Vector2, c: Color, fade: float) -> void:
	var xs: Array = [tl.x, tl.x + fade, br.x - fade, br.x]
	var ys: Array = [tl.y, tl.y + fade, br.y - fade, br.y]
	var a_top: float = 0.09
	var a_bot: float = 0.025
	for i in 3:
		for j in 3:
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var p := Vector2(float(xs[k.x]), float(ys[k.y]))
				var inner: bool = (k.x == 1 or k.x == 2) and (k.y == 1 or k.y == 2)
				var t: float = clampf((p.y - tl.y) / maxf(1.0, br.y - tl.y), 0.0, 1.0)
				pts.append(p)
				cols.append(Color(c, lerpf(a_top, a_bot, t) if inner else 0.0))
			draw_polygon(pts, cols)


func _text(t: String, center: Vector2, fs: int, col: Color, shadow: bool) -> void:
	var sz: Vector2 = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(round(center.x - sz.x * 0.5), round(center.y + sz.y * 0.25))
	if shadow:
		draw_string(_font, pos + Vector2(3, 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HT.OUTLINE)
	draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_link(a: String, b: String, s: float) -> void:
	var na: Dictionary = MU.node(a)
	var nb: Dictionary = MU.node(b)
	var p1: Vector2 = _pos(float(na["x"]), float(na["y"]))
	var p2: Vector2 = _pos(float(nb["x"]), float(nb["y"]))
	var oa: bool = MU.rank(a) > 0
	var ob: bool = MU.rank(b) > 0
	var mode: String = "off"
	if oa and ob:
		mode = "on"
	elif oa or ob:
		mode = "off" if MU.excluded(b if oa else a) else "near"
	var col: Color = HT.MARK
	if mode == "near":
		col = HT.RIM_HI
	elif mode == "on":
		if str(na["branch"]) == "kopru" or str(nb["branch"]) == "kopru":
			col = branch_color("kopru")
		elif a == "root":
			col = branch_color(str(nb["branch"]))
		else:
			col = branch_color(str(na["branch"]))
	var w: float = maxf(2.0, round(4.0 * s))
	if a == "root":
		_draw_root_link(p1, p2, b, mode, col, w, s)
		return
	var pts := PackedVector2Array([p1, p2])
	if mode == "on":
		draw_polyline(pts, Color(col, 0.16), w * 3.0)
		draw_polyline(pts, col, w + 1.0)
	elif mode == "near":
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], col, w, 6.0 * maxf(s, 0.5))
	else:
		draw_polyline(pts, col, w)


static func root_link_points(root_c: Vector2, node_c: Vector2, node_half: float, below: float, s: float) -> PackedVector2Array:
	var t: float = clampf((node_c.x - root_c.x) / (6.0 * UX * s), -1.0, 1.0)
	var ang: float = t * PI * 0.25
	var nrm := Vector2(sin(ang), -cos(ang))
	var p0: Vector2 = node_c + Vector2(0, node_half + below)
	var p3: Vector2 = root_c + nrm * (SIZES["root"].y * 0.5 - 4.0) * s
	var dy: float = maxf(24.0 * s, p3.y - p0.y)
	var c1: Vector2 = p0 + Vector2(0, dy * 0.9)
	var c2: Vector2 = p3 + nrm * dy * 0.9
	var n: int = 48
	var pts := PackedVector2Array()
	for i in n + 1:
		var k: float = float(i) / float(n)
		var u: float = 1.0 - k
		pts.append(p0 * u * u * u + c1 * 3.0 * u * u * k + c2 * 3.0 * u * k * k + p3 * k * k * k)
	return pts


func _draw_root_link(root_c: Vector2, node_c: Vector2, b: String, mode: String, col: Color, w: float, s: float) -> void:
	var kind: String = str(MU.node(b).get("kind", "stat"))
	var half: float = (SIZES.get(kind, Vector2(60, 60)) as Vector2).y * 0.5 * s
	var below: float = (16.0 if MU.max_rank(b) > 1 else 2.0) * s
	var pts: PackedVector2Array = root_link_points(root_c, node_c, half, below, s)
	match mode:
		"on":
			draw_polyline(pts, Color(col, 0.14), w * 3.0, true)
			draw_polyline(pts, col, w + 1.0, true)
		"near":
			draw_polyline(pts, Color(col, 0.75), w, true)
		_:
			draw_polyline(pts, col, w, true)
