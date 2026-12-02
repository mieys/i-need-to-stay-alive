extends Control

## RUH AĞACI GÖRÜNÜMÜ (madde 888): Ruh Mağazası GELİŞTİRMELER sayfasındaki yetenek ağacı (masaüstü + telefon aynı denetim).
## Veri / kurallar meta_upgrades.gd'de (NODES, links(), state()); burası yalnız çizer ve seçimi bildirir. Görünüm onaylı HTML prototipiyle aynı
## (docs/oneri/ruh_agaci_prototip.html, madde 881): kökten yukarı dallanan 4 dal + köprüler, piksel basamaklı şekiller (stat = pahlı kare,
## özel etki = sekizgen, çatal = altıgen, ana taş = elmas), dal şeridi, "ya da" yazıları, kademe noktaları.
## Taban ölçü BASE_W x BASE_H (1 sanat px = 3 ekran px'lik ikonlar 48 px); alan küçükse orantılı küçülür, büyükse 1'de kalıp ortalanır.
## Tıklama SEÇER (node_selected); seçili düğüme yeniden basmak ALIR (node_activated) - kazara alım olmasın. Gamepad/klavye: düğümler odaklanabilir.

const MU := preload("res://scripts/meta_upgrades.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const StatIconRef := preload("res://scripts/stat_icon.gd")
const SOUL_TEX := "res://assets/ui/ruh_kiymigi/ruh_kiymigi.png"
const FONT_PATH := "res://assets/fonts/m5x7.ttf"

signal node_selected(id: String)
signal node_activated(id: String)

const UX := 80.0 ## ızgara birimi (yatay)
const UY := 85.0 ## ızgara birimi (dikey)
const PADX := 48.0
const BASE_W := PADX * 2.0 + 14.0 * UX ## x 1..15
const BASE_H := 652.0
const RIM := 3.0 ## kenar kalınlığı = 1 sanat pikseli
const SIZES := {"stat": Vector2(60, 60), "notable": Vector2(68, 68), "fork": Vector2(72, 80), "key": Vector2(96, 96), "root": Vector2(84, 84)}

var selected: String = ""
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _buttons: Dictionary = {} ## id -> NodeButton
var _font: Font = null
var _time: float = 0.0
var _any_pulse: bool = false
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


## Düğüm durumuna göre renkler: [dış hat, kenar, iç, ikon çarpanı].
static func node_colors(id: String) -> Array:
	var n: Dictionary = MU.node(id)
	var bc: Color = branch_color(str(n.get("branch", "")))
	var st: String = MU.state(id)
	var own: bool = MU.rank(id) > 0
	var ol: Color = HT.OUTLINE
	var rim: Color = HT.MARK
	var fill: Color = HT.INSET
	var mod := Color(0.62, 0.58, 0.52, 0.42) ## kilitli: soluk, kahveye çekik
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


## ---------------------------------------------------------------- piksel basamaklı çokgen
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


## kind'a göre köşe noktaları; o = içe alma (px). Şekil (0,0)-(w,h) kutusunda.
static func shape_points(kind: String, w: float, h: float, o: float) -> PackedVector2Array:
	if kind == "key":
		o *= 1.42 ## elmasın köşegen kenarı ~3 px kalınlıkta kalsın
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


## Bir düğüm şeklini (dış hat + kenar + iç + ikon) verilen kutuya çizer. Ağaç düğmeleri ve mağazanın ayrıntı simgesi bunu kullanır.
## glow: kenar renginde dış hale (0 = yok); ring: seçili altın halka.
static func draw_node_shape(ci: CanvasItem, id: String, box: Rect2, glow: float = 0.0, ring: bool = false, hover: bool = false) -> void:
	var n: Dictionary = MU.node(id)
	var kind: String = str(n.get("kind", "stat"))
	var w: float = box.size.x
	var h: float = box.size.y
	var cols: Array = node_colors(id)
	var rim: Color = cols[1]
	if hover:
		rim = rim.lightened(0.2)
	if glow > 0.0:
		var g: Color = rim
		g.a = glow
		ci.draw_colored_polygon(_offset(stairs(shape_points(kind, w + 12.0, h + 12.0, 0.0)), box.position - Vector2(6, 6)), g)
	if ring:
		ci.draw_colored_polygon(_offset(stairs(shape_points(kind, w + 8.0, h + 8.0, 0.0)), box.position - Vector2(4, 4)), HT.ACCENT)
	ci.draw_colored_polygon(_offset(stairs(shape_points(kind, w, h, 0.0)), box.position), cols[0])
	ci.draw_colored_polygon(_offset(stairs(shape_points(kind, w, h, RIM)), box.position), rim)
	ci.draw_colored_polygon(_offset(stairs(shape_points(kind, w, h, RIM * 2.0)), box.position), cols[2])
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


## ---------------------------------------------------------------- düğme
class NodeButton extends Button:
	var nid: String = ""
	var view: Control = null
	var hovered_now: bool = false

	func _draw() -> void:
		var v = view ## tipsiz: çizim dış sınıfın örnek yöntemiyle (iç sınıftan dış sabitlere bağımlı kalmasın)
		if v != null:
			v._draw_button(self)


## NodeButton._draw buradan çizer (düğmenin kendi çizim bildirimi sırasında çağrılır).
func _draw_button(b: Button) -> void:
	var nid: String = str(b.get("nid"))
	var st: String = MU.state(nid)
	var glow: float = 0.0
	if MU.rank(nid) > 0 or st == "max" or st == "root":
		glow = 0.22
	elif st == "can":
		glow = 0.10 + 0.10 * sin(_time * 2.6)
	draw_node_shape(b, nid, Rect2(Vector2.ZERO, b.size), glow, selected == nid, bool(b.get("hovered_now")))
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


## ---------------------------------------------------------------- kurulum
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(0, 360)


func _ready() -> void:
	_font = load(FONT_PATH) as Font if ResourceLoader.exists(FONT_PATH) else get_theme_default_font()
	for n: Dictionary in MU.NODES:
		var id: String = str(n["id"])
		var b := NodeButton.new()
		b.nid = id
		b.view = self
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for sname: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
		## ad + açıklama (yan panel sade tutulduğu için ayrıntı burada, madde 892)
		b.tooltip_text = Loc.t(str(MU.node(id).get("name", ""))) + "\n" + Loc.t(str(MU.node(id).get("desc", "")))
		b.set_meta("sid", "node:" + id) ## mağazanın yeniden kurulumda odağı geri vermesi için (_restore_view)
		b.pressed.connect(_on_pressed.bind(id))
		b.focus_entered.connect(_on_focus.bind(id))
		b.mouse_entered.connect(func() -> void:
			b.hovered_now = true
			b.queue_redraw())
		b.mouse_exited.connect(func() -> void:
			b.hovered_now = false
			b.queue_redraw())
		add_child(b)
		_buttons[id] = b
		if MU.state(id) == "can" and MU.rank(id) == 0:
			_any_pulse = true
	resized.connect(_layout)
	_layout()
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
	return _origin + Vector2(PADX + (x - 1.0) * UX, BASE_H - 50.0 - y * UY) * _scale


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
	queue_redraw()


func select(id: String) -> void:
	if selected == id:
		return
	selected = id
	for b: Button in _buttons.values():
		b.queue_redraw()
	node_selected.emit(id)


func _on_pressed(id: String) -> void:
	if selected == id:
		node_activated.emit(id)
	else:
		select(id)


## Klavye/gamepad ile gelen odak seçer; fare tıklaması zaten _on_pressed'den geçer (orada seçili değilse seçer).
func _on_focus(id: String) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		select(id)


## ---------------------------------------------------------------- çizim (şerit, bağlantı, yazılar)
func _draw() -> void:
	var s: float = _scale
	## dal şeritleri: aşağıdan yukarı koyulaşan çok soluk renk. Kullanıcı (2026-12-02, madde 891): "keskin bitişli olmasın, içindekiler
	## dışarı taşmış görünüyor" -> şerit ana taş elmaslarını da içine alacak kadar geniş (cx +-1.75 birim) ve DÖRT kenarı yumuşak söner
	## (3x3 ızgara, dış halka saydam; renk yalnız kenarlarda gradyan, bant/dither yok).
	for b: String in ["talih", "can", "kalkan", "saldiri"]:
		var cx: float = float(MU.BRANCHES[b]["x"])
		_draw_soft_lane(_pos(cx - 1.75, 6.95), _pos(cx + 1.75, 0.45), branch_color(b), 46.0 * s)
	## bağlantılar
	for l: Array in MU.links():
		_draw_link(str(l[0]), str(l[1]), s)
	## dal adları + "ya da"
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


## Kenarları yumuşak dikdörtgen: tl sol üst, br sağ alt; fade = kenardan içe sönme genişliği. Renk yukarıda koyu, aşağıda soluk.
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
	var pts := PackedVector2Array()
	if a == "root":
		## kökten çıkanlar kıvrık (gövde ayrılıyor gibi): kübik eğri
		var c1: Vector2 = p1 + Vector2(0, -70.0 * s)
		var c2: Vector2 = p2 + Vector2(0, 60.0 * s)
		for i in 21:
			var t: float = float(i) / 20.0
			var u: float = 1.0 - t
			pts.append(p1 * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + p2 * t * t * t)
	else:
		pts = PackedVector2Array([p1, p2])
	var w: float = maxf(2.0, round(4.0 * s))
	if mode == "on":
		draw_polyline(pts, Color(col, 0.16), w * 3.0)
		draw_polyline(pts, col, w + 1.0)
	elif mode == "near":
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], col, w, 6.0 * maxf(s, 0.5))
	else:
		draw_polyline(pts, col, w)
