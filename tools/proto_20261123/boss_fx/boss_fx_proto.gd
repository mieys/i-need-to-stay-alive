extends Node2D

## BOSS ÖZEL EFEKT PROTOTİPLERİ (2026-11-23, kullanıcı: "yeni eklenen bossların özel efektleri eksik ve kalitesiz, (kendi özel efekt
## assetlerinin bulunduğu özel efektler hariç) eksik ve kötü olanlar için yeni özel efektler hazırlar mısın onayıma sun").
## Oyun koduna dokunmaz: boss_fx_capture.gd gerçek yeteneği tetikler, oyunun çizimini GİZLER (hasar yine işler), bunu aynı veriyle doğurur.
## Çizim SANAT PİKSELİ çözünürlüğündeki bir SubViewport'a yapılır (Layer): her parça tam bir sanat pikseli = `art` dünya px
## (Gonca 1,6 = tohumlarıyla aynı, Medusa 2,0 = Üç Kardeş ile aynı, oyuncu üstü 1,0). Dither yok: saydamlık düz bantlar (_band).
## effect: ring / drain / blink (Gonca) · gaze / snake / dash / petrify (Medusa) · poison (oyuncu). variant: "A" / "B".

const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")

## Gonca: bossun mor taç yaprakları, koyu yeşil gövde, pembe halka, turuncu göbek
const G_OUT := Color(0.16, 0.07, 0.15)
const G_DEEP := Color(0.38, 0.16, 0.36)
const G_MID := Color(0.62, 0.32, 0.58)
const G_PINK := Color(0.92, 0.56, 0.82)
const G_LIGHT := Color(1.0, 0.86, 0.96)
const G_LEAF_D := Color(0.10, 0.22, 0.18)
const G_POLLEN := Color(1.0, 0.70, 0.22)
const DIRT_D := Color(0.19, 0.13, 0.09)
const DIRT := Color(0.35, 0.25, 0.16)
const DIRT_L := Color(0.55, 0.42, 0.28)
## Medusa: yeşil yılan saçı, altın, krem; taş; kum
const M_OUT := Color(0.06, 0.11, 0.05)
const M_DEEP := Color(0.17, 0.34, 0.11)
const M_MID := Color(0.44, 0.68, 0.20)
const M_LIGHT := Color(0.78, 0.92, 0.42)
const M_CREAM := Color(1.0, 0.98, 0.82)
const M_GOLD := Color(1.0, 0.82, 0.30)
const S_D := Color(0.24, 0.23, 0.21)
const S_M := Color(0.52, 0.50, 0.46)
const S_L := Color(0.76, 0.74, 0.68)
const S_HI := Color(0.93, 0.91, 0.86)
const SA_D := Color(0.52, 0.37, 0.20)
const SA_M := Color(0.78, 0.62, 0.38)
const SA_L := Color(0.96, 0.87, 0.64)
## Zehir
const V_D := Color(0.14, 0.28, 0.05)
const V_M := Color(0.45, 0.72, 0.16)
const V_L := Color(0.76, 0.96, 0.38)

const SKULL := [".###.", "#####", "#.#.#", "#####", ".#.#."]


class Pen extends Node2D:
	var fx: Node = null
	var id: int = 0

	func _draw() -> void:
		if fx != null and is_instance_valid(fx):
			fx.call("paint", self, id)


## Sanat pikseli tuvali: SubViewport (half*2 sanat px) + onu `art` katı NEAREST gösteren Sprite2D (premul karışım).
class Layer extends Node2D:
	var art: float = 2.0
	var half: Vector2i = Vector2i(64, 64)
	var pen: Pen = null

	func setup(fx: Node, layer_id: int, p_art: float, half_world: Vector2) -> void:
		art = p_art
		half = Vector2i(ceili(half_world.x / art), ceili(half_world.y / art))
		var vp := SubViewport.new()
		vp.size = half * 2
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(vp)
		pen = Pen.new()
		pen.fx = fx
		pen.id = layer_id
		pen.position = Vector2(half)
		vp.add_child(pen)
		var spr := Sprite2D.new()
		spr.texture = vp.get_texture()
		spr.centered = false
		spr.position = -Vector2(half) * art
		spr.scale = Vector2.ONE * art
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		spr.material = mat
		add_child(spr)


var effect: String = "ring"
var variant: String = "A"
var data: Dictionary = {}
var source: Node2D = null ## boss
var target: Node2D = null ## oyuncu (oyuncu üstü efektler)
var art: float = 2.0

var _t: float = 0.0
var _life: float = 1.0
var _built: bool = false
var _ground: Layer = null
var _top: Layer = null
var _anchor: Vector2 = Vector2.ZERO
var _follow: Node2D = null
var _follow_off: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()

## efekt durumları
var _R: float = 80.0
var _warn: float = 0.5
var _fire: float = 0.3
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _list_a: Array = []
var _list_b: Array = []
var _list_c: Array = []
var _dirs: Array = []
var _lens: Array = []
var _aim: float = 0.0
var _hist: Array = []
var _petrify_fx: Node = null


func _ready() -> void:
	_rng.seed = 7
	process_priority = 100
	_build.call_deferred()


func _build() -> void:
	if not is_inside_tree():
		return
	_anchor = global_position
	match effect:
		"ring":
			_setup_ring()
		"drain":
			_setup_drain()
		"blink":
			_setup_blink()
		"gaze":
			_setup_gaze()
		"snake":
			_setup_snake()
		"dash":
			_setup_dash()
		"petrify":
			_setup_petrify()
		"poison":
			_setup_poison()
	_built = true


func _make_layer(layer_id: int, half_world: Vector2, ground: bool, z: int = 6) -> Layer:
	var l := Layer.new()
	l.setup(self, layer_id, art, half_world)
	get_tree().current_scene.add_child(l)
	if ground:
		GroundSlotScript.place(l)
	else:
		l.z_index = z
		l.z_as_relative = false
	l.global_position = _snap(_anchor)
	return l


func _snap(p: Vector2) -> Vector2:
	return (p / art).round() * art


## dünya -> katman sanat pikseli
func _A(world: Vector2) -> Vector2:
	var l: Layer = _ground if _ground != null else _top
	return (world - l.global_position) / art


func _process(delta: float) -> void:
	if not _built:
		return
	_t += delta
	if _t >= _life:
		_cleanup()
		queue_free()
		return
	if _follow != null and is_instance_valid(_follow):
		_anchor = _follow.global_position + _follow_off
		for l: Layer in [_ground, _top]:
			if l != null:
				l.global_position = _snap(_anchor)
	match effect:
		"dash":
			_tick_dash(delta)
		"petrify":
			_tick_petrify()
		"poison":
			_tick_poison(delta)
		"blink":
			_tick_particles(delta)
		"ring":
			pass
	for l: Layer in [_ground, _top]:
		if l != null:
			l.pen.queue_redraw()


func _exit_tree() -> void:
	_cleanup()


func _cleanup() -> void:
	for l: Layer in [_ground, _top]:
		if l != null and is_instance_valid(l):
			l.queue_free()
	_ground = null
	_top = null


func paint(c: CanvasItem, layer_id: int) -> void:
	match effect:
		"ring":
			_paint_ring(c, layer_id)
		"drain":
			_paint_drain(c, layer_id)
		"blink":
			_paint_blink(c, layer_id)
		"gaze":
			_paint_gaze(c, layer_id)
		"snake":
			_paint_snake(c, layer_id)
		"dash":
			_paint_dash(c, layer_id)
		"petrify":
			_paint_petrify(c, layer_id)
		"poison":
			_paint_poison(c, layer_id)


# ==================================================================================================== çizim yardımcıları
static func _band(a: float, n: float = 4.0) -> float:
	return clampf(ceilf(clampf(a, 0.0, 1.0) * n) / n, 0.0, 1.0)


static func _eo(x: float) -> float:
	var k: float = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


static func _ss(x: float) -> float:
	var k: float = clampf(x, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _bez(a: Vector2, m: Vector2, b: Vector2, s: float) -> Vector2:
	return a.lerp(m, s).lerp(m.lerp(b, s), s)


## 1 sanat pikseli kontürlü dolu çokgen
func _poly_ol(c: CanvasItem, pts: PackedVector2Array, fill: Color, ol: Color) -> void:
	if pts.size() < 3:
		return
	for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		c.draw_set_transform(o)
		c.draw_colored_polygon(pts, ol)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_colored_polygon(pts, fill)


func _dot(c: CanvasItem, p: Vector2, col: Color) -> void:
	c.draw_rect(Rect2(p.floor(), Vector2.ONE), col)


## 4 kollu parıltı (büyüyüp küçülen, nokta nokta değil)
func _star(c: CanvasItem, p: Vector2, s: float, core: Color, arm: Color) -> void:
	if s < 0.5:
		return
	var q: Vector2 = p.floor()
	var r: float = roundf(s)
	c.draw_rect(Rect2(q.x - r, q.y, r * 2.0 + 1.0, 1.0), arm)
	c.draw_rect(Rect2(q.x, q.y - r, 1.0, r * 2.0 + 1.0), arm)
	if r >= 2.0:
		c.draw_rect(Rect2(q.x - 1.0, q.y, 3.0, 1.0), core)
		c.draw_rect(Rect2(q.x, q.y - 1.0, 1.0, 3.0), core)
	else:
		c.draw_rect(Rect2(q, Vector2.ONE), core)


func _petal(c: CanvasItem, p: Vector2, ang: float, size: float, fill: Color, ol: Color) -> void:
	var d := Vector2.from_angle(ang) * size
	var n := Vector2(-d.y, d.x) * 0.5
	_poly_ol(c, PackedVector2Array([p - d, p + n, p + d, p - n]), fill, ol)


func _chunk(c: CanvasItem, p: Vector2, size: float, rot: float, fill: Color, ol: Color, hi: Color) -> void:
	var pts := PackedVector2Array()
	for i in 5:
		var a: float = rot + TAU * float(i) / 5.0
		var rr: float = size * (0.75 + 0.25 * float((i * 7) % 3) / 2.0)
		pts.append(p + Vector2(cos(a), sin(a)) * rr)
	_poly_ol(c, pts, fill, ol)
	_dot(c, p + Vector2(-size * 0.4, -size * 0.4), hi)


func _ellipse_fill(c: CanvasItem, p: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 0.5 or ry < 0.5:
		return
	c.draw_set_transform(p, 0.0, Vector2(1.0, ry / rx))
	c.draw_circle(Vector2.ZERO, rx, col)
	c.draw_set_transform(Vector2.ZERO)


## yumuşak toz/buğu topağı: kontürsüz, iki düz bant (dither yok)
func _puff(c: CanvasItem, p: Vector2, r: float, col: Color, a: float, light: Color) -> void:
	if r < 0.8 or a <= 0.0:
		return
	c.draw_circle(p, r, Color(col, a))
	c.draw_circle(p + Vector2(-r * 0.25, -r * 0.25), r * 0.55, Color(light, a))


## dalgalı kök çizgisi (yerden çıkan mor kök)
func _root(c: CanvasItem, from: Vector2, ang: float, ph: float, length: float, a: float, thick: float = 1.0) -> void:
	if length < 2.0 or a <= 0.0:
		return
	var d := Vector2.from_angle(ang)
	var n := Vector2(-d.y, d.x)
	var pts := PackedVector2Array()
	var s: float = 0.0
	while s < length:
		pts.append(from + d * s + n * sin(s * 0.13 + ph) * 2.2)
		s += 3.0
	var end: Vector2 = from + d * length + n * sin(length * 0.13 + ph) * 2.2
	pts.append(end)
	if pts.size() < 2:
		return
	c.draw_polyline(pts, Color(G_OUT, a), 2.0 + thick)
	c.draw_polyline(pts, Color(G_MID, a), thick)
	c.draw_colored_polygon(PackedVector2Array([end + d * 3.0, end + n * 1.5, end - n * 1.5]), Color(G_PINK, a))


## kırık kenarlı halka bandı: ilerledikçe hilallere bölünür
func _break_ring(c: CanvasItem, ctr: Vector2, r: float, thick: float, a: float, gap: float, ol: Color, mid: Color, hi: Color, segs: int = 8) -> void:
	for i in segs:
		var a0: float = TAU * float(i) / float(segs) + gap * PI / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs) - gap * PI / float(segs)
		if a1 - a0 < 0.05:
			continue
		c.draw_arc(ctr, r, a0, a1, 18, Color(ol, 0.7 * a), thick + 2.0)
		c.draw_arc(ctr, r, a0, a1, 18, Color(mid, 0.95 * a), thick)
		var inset: float = (a1 - a0) * 0.18
		c.draw_arc(ctr, r - thick * 0.3, a0 + inset, a1 - inset, 14, Color(hi, 0.95 * a), maxf(thick * 0.35, 1.0))


# ==================================================================================================== 1) GONCA DİKEN HALKASI
func _setup_ring() -> void:
	art = 1.6
	_warn = float(data.get("warn", 0.5))
	_R = float(data.get("radius", 140.0)) / art
	_life = _warn + 0.62
	if source != null and is_instance_valid(source):
		_follow = source
	for i in 8:
		_list_a.append({"a": TAU * float(i) / 8.0 + _rng.randf_range(-0.2, 0.2), "ph": _rng.randf() * TAU, "len": _rng.randf_range(0.86, 0.98)})
	## diken tacı: halkanın kenarında dışa eğik, kıvrık dikenler (iç dikenler kalabalık yaptı - çıkarıldı)
	for i in 24:
		var a: float = TAU * float(i) / 24.0 + _rng.randf_range(-0.06, 0.06)
		var rr: float = _R * _rng.randf_range(0.88, 0.97)
		var p := Vector2(cos(a), sin(a)) * rr
		_list_b.append({"p": p, "h": _rng.randf_range(15.0, 21.0) * (0.8 if i % 2 == 1 else 1.0), "w": _rng.randf_range(3.0, 4.0),
				"d": absf(wrapf(a - PI * 0.5, -PI, PI)) / PI * 0.07, "lean": signf(p.x) if absf(p.x) > 4.0 else 0.0})
	_list_b.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["p"] as Vector2).y < (y["p"] as Vector2).y)
	var np: int = 10 if variant == "A" else 30
	for i in np:
		_list_c.append({"a": TAU * float(i) / float(np) + _rng.randf_range(-0.2, 0.2), "spd": _rng.randf_range(38.0, 70.0),
				"rot": _rng.randf() * TAU, "lift": _rng.randf_range(30.0, 55.0), "r0": _rng.randf_range(0.7, 1.0)})
	_ground = _make_layer(0, Vector2(_R + 14.0, _R + 14.0) * art, true)
	_top = _make_layer(1, Vector2(_R + 18.0, _R + 30.0) * art, false, 6)


func _paint_ring(c: CanvasItem, layer_id: int) -> void:
	var head := Vector2(0.0, -26.0) ## çiçek başı (sanat px, Gonca 1,6)
	if layer_id == 0:
		if _t < _warn:
			var k: float = _t / _warn
			if variant == "A":
				c.draw_circle(Vector2.ZERO, _R, Color(G_DEEP, 0.10 + 0.08 * _band(k)))
				for r: Dictionary in _list_a:
					_root(c, Vector2.from_angle(r["a"]) * 5.0, r["a"], r["ph"], _R * float(r["len"]) * _eo(k), 1.0)
			else:
				c.draw_circle(Vector2.ZERO, _R, Color(G_PINK, 0.07 + 0.05 * _band(k)))
				c.draw_circle(Vector2.ZERO, _R * _band(k, 5.0), Color(G_PINK, 0.13))
			c.draw_arc(Vector2.ZERO, _R, 0.0, TAU, 128, Color(G_OUT, 0.6), 3.0)
			c.draw_arc(Vector2.ZERO, _R, 0.0, TAU, 128, Color(G_LIGHT if variant == "B" else G_PINK, 0.5 + 0.4 * _band(0.5 + 0.5 * sin(_t * 18.0))), 1.0)
			return
		var e: float = _t - _warn
		var fade: float = _band(1.0 - e / 0.45)
		if variant == "A":
			c.draw_circle(Vector2.ZERO, _R, Color(G_DEEP, 0.16 * fade))
			for r2: Dictionary in _list_a:
				_root(c, Vector2.from_angle(r2["a"]) * 5.0, r2["a"], r2["ph"], _R * float(r2["len"]), fade * 0.85, 1.0)
			var s: float = _eo(e / 0.22)
			_break_ring(c, Vector2.ZERO, lerpf(_R * 0.3, _R, s), lerpf(6.0, 2.0, s), _band(1.0 - e / 0.4), clampf((e - 0.16) / 0.22, 0.0, 1.0) * 0.75, G_OUT, G_PINK, G_LIGHT)
		else:
			var s2: float = _eo(e / 0.24)
			var rr: float = lerpf(_R * 0.25, _R, s2)
			var th: float = lerpf(5.0, 2.0, s2)
			c.draw_circle(Vector2.ZERO, rr, Color(G_PINK, 0.12 * fade))
			_break_ring(c, Vector2.ZERO, rr, th, _band(1.0 - e / 0.42), clampf((e - 0.2) / 0.22, 0.0, 1.0) * 0.8, G_OUT, G_MID, G_LIGHT, 10)
			var fk: float = 1.0 - e / 0.12
			if fk > 0.0:
				c.draw_circle(Vector2.ZERO, 12.0 * fk + 2.0, Color(G_LIGHT, 0.9))
		return
	## üst katman
	if _t < _warn:
		if variant == "B":
			var k2: float = _t / _warn
			for i in 10:
				var ki: float = clampf((_t - float(i) * 0.025) / (_warn * 0.85), 0.0, 1.0)
				if ki <= 0.0 or ki >= 1.0:
					continue
				var a: float = TAU * float(i) / 10.0 + ki * 2.2
				var p: Vector2 = Vector2(cos(a), sin(a)) * _R * (1.0 - ki) + head * ki
				_star(c, p, 2.0 if ki < 0.7 else 1.0, G_LIGHT, G_POLLEN)
			_star(c, head, 1.0 + 3.0 * k2, Color.WHITE, G_POLLEN)
		return
	var e2: float = _t - _warn
	if variant == "A":
		for s3: Dictionary in _list_b:
			var le: float = e2 - float(s3["d"])
			if le <= 0.0:
				continue
			var grow: float = _eo(le / 0.10)
			var back: float = clampf((le - 0.26) / 0.16, 0.0, 1.0)
			var h: float = float(s3["h"]) * grow * (1.0 - back)
			if h < 1.0:
				continue
			_spike(c, s3["p"], h, float(s3["w"]) * (1.0 - back * 0.5), float(s3["lean"]))
		for p2: Dictionary in _list_c:
			var pa: float = _band(1.0 - e2 / 0.55)
			if pa <= 0.0:
				continue
			var dd := Vector2.from_angle(p2["a"])
			var pos: Vector2 = dd * (_R * float(p2["r0"]) + float(p2["spd"]) * e2) + Vector2(0.0, -float(p2["lift"]) * e2 + 70.0 * e2 * e2)
			_petal(c, pos, float(p2["rot"]) + e2 * 9.0, 2.6, Color(G_PINK, pa), Color(G_OUT, pa))
	else:
		var s4: float = _eo(e2 / 0.24)
		var rr2: float = lerpf(_R * 0.25, _R, s4)
		var pa2: float = _band(1.0 - e2 / 0.5)
		for p3: Dictionary in _list_c:
			var ang: float = float(p3["a"]) + e2 * 2.5
			var out: float = maxf(0.0, e2 - 0.24) * float(p3["spd"])
			var pos2: Vector2 = Vector2.from_angle(ang) * (rr2 + out) + Vector2(0.0, 40.0 * maxf(0.0, e2 - 0.24) * maxf(0.0, e2 - 0.24) * 10.0)
			if pa2 > 0.0:
				_petal(c, pos2, ang + PI * 0.5 + e2 * 6.0, 3.6, Color(G_PINK if int(p3["spd"]) % 2 == 0 else G_LIGHT, pa2), Color(G_OUT, pa2))
		var fk2: float = 1.0 - e2 / 0.16
		if fk2 > 0.0:
			_star(c, head, 6.0 * fk2, Color.WHITE, G_POLLEN)


func _spike(c: CanvasItem, base: Vector2, h: float, w: float, lean: float) -> void:
	## kıvrık diken: omurga ikinci derece eğri (önce içe, uçta dışa kıvrılır), genişlik uca doğru incelir
	var tip: Vector2 = base + Vector2(lean * h * 0.38, -h)
	var ctrl: Vector2 = base + Vector2(-lean * w * 0.5, -h * 0.55)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in 6:
		var t: float = float(j) / 5.0
		var sp: Vector2 = _bez(base, ctrl, tip, t)
		var ww: float = w * (1.0 - t) * (1.0 - t * 0.15)
		left.append(sp - Vector2(ww, 0.0))
		right.append(sp + Vector2(ww, 0.0))
	var poly := PackedVector2Array(left)
	for j2 in range(right.size() - 2, -1, -1):
		poly.append(right[j2])
	_poly_ol(c, poly, G_DEEP, G_OUT)
	var lit := PackedVector2Array()
	for j3 in 6:
		lit.append(_bez(base, ctrl, tip, float(j3) / 5.0) + Vector2(w * 0.1 * (1.0 - float(j3) / 5.0), 0.0))
	for j4 in range(right.size() - 2, -1, -1):
		lit.append(right[j4])
	c.draw_colored_polygon(lit, G_MID)
	var tipz := PackedVector2Array([left[3], left[4], tip, right[4], right[3]])
	c.draw_colored_polygon(tipz, G_PINK)
	_dot(c, tip, G_LIGHT)
	c.draw_rect(Rect2(floorf(base.x - w - 1.0), floorf(base.y - 1.0), ceilf(w * 2.0 + 3.0), 2.0), DIRT_D)


# ==================================================================================================== 2) GONCA KAN BAĞI (Filiz ölünce)
func _setup_drain() -> void:
	art = 1.6
	_from = global_position
	_to = Vector2(data.get("to", global_position))
	if source != null and is_instance_valid(source):
		_to = source.global_position + Vector2(0.0, -30.0)
	_life = 1.1 if variant == "A" else 1.0
	_anchor = (_from + _to) * 0.5
	var half := Vector2(absf(_to.x - _from.x) * 0.5 + 60.0, absf(_to.y - _from.y) * 0.5 + 80.0)
	_top = _make_layer(1, half, false, 7)
	for i in 4:
		_list_a.append({"x": _rng.randf_range(-7.0, 7.0), "ph": _rng.randf() * TAU, "rot": _rng.randf() * TAU, "vx": _rng.randf_range(-30.0, 30.0)})


func _paint_drain(c: CanvasItem, _layer_id: int) -> void:
	var f: Vector2 = _A(_from)
	var b: Vector2 = _A(_to)
	var lift := Vector2(0.0, -26.0)
	var mid: Vector2 = (f + b) * 0.5 + lift
	if variant == "A":
		## Filiz'in olduğu yerde pembe sıçrama
		if _t < 0.2:
			var k: float = _t / 0.2
			c.draw_arc(f, 2.0 + 7.0 * k, 0.0, TAU, 20, Color(G_PINK, _band(1.0 - k)), 2.0)
		## öz damlaları: kavisli yoldan bossa akar, arkalarında incelen iz
		for i in 5:
			var k2: float = clampf((_t - float(i) * 0.06) / 0.42, 0.0, 1.0)
			if k2 <= 0.0 or k2 >= 1.0:
				continue
			var s: float = _ss(k2)
			var p: Vector2 = _bez(f, mid, b, s)
			var tr := PackedVector2Array()
			for j in 6:
				tr.append(_bez(f, mid, b, clampf(s - float(j) * 0.022, 0.0, 1.0)))
			c.draw_polyline(tr, Color(G_PINK, 0.55), 2.0)
			c.draw_circle(p, 3.0, G_OUT)
			c.draw_circle(p, 2.0, G_PINK)
			_dot(c, p + Vector2(-1.0, -1.0), G_LIGHT)
		## bossa varış: yara parlaması + solan yapraklar dökülür
		var ak: float = (_t - 0.46) / 0.22
		if ak > 0.0 and ak < 1.0:
			_star(c, b, 5.0 * (1.0 - ak), Color.WHITE, G_PINK)
			c.draw_arc(b, 3.0 + 9.0 * ak, 0.0, TAU, 24, Color(G_PINK, _band(1.0 - ak)), 2.0)
		for i2 in 3:
			var lt: float = _t - 0.5 - float(i2) * 0.07
			if lt <= 0.0 or lt >= 0.55:
				continue
			var pa: float = _band(1.0 - lt / 0.55)
			var w: Dictionary = _list_a[i2]
			var pos: Vector2 = b + Vector2(float(w["x"]), -14.0) + Vector2(sin(lt * 9.0 + float(w["ph"])) * 4.0, lt * 36.0)
			_petal(c, pos, float(w["rot"]) + lt * 7.0, 2.6, Color(G_DEEP if i2 == 1 else G_MID, pa), Color(G_OUT, pa))
		return
	## B: Bağ Kopması - Filiz'den bossa pembe bağ uzanır, ortasından kopar, iki yarısı geri çekilir, bossa yaprak saçılır
	var grow: float = _eo(_t / 0.22)
	var snap_t: float = 0.36
	var dvec: Vector2 = b - f
	var n: Vector2 = Vector2(-dvec.y, dvec.x).normalized()
	if _t < snap_t:
		var pts := PackedVector2Array()
		for j in 25:
			var sj: float = float(j) / 24.0 * grow
			pts.append(f.lerp(b, sj) + n * sin(sj * TAU * 2.0 - _t * 14.0) * 3.0 * sin(sj * PI) + lift * sin(sj * PI) * 0.6)
		var flash: bool = _t > 0.28
		c.draw_polyline(pts, Color(G_PINK, 0.45), 4.0)
		c.draw_polyline(pts, G_LIGHT if not flash else Color.WHITE, 2.0 if flash else 1.0)
		var pk: float = fmod(_t * 3.2, 1.0) * grow
		_star(c, f.lerp(b, pk) + lift * sin(pk * PI) * 0.6, 1.5, Color.WHITE, G_PINK)
		return
	var r: float = _eo((_t - snap_t) / 0.3)
	var a: float = _band(1.0 - r)
	if a > 0.0:
		for side in 2:
			var pts2 := PackedVector2Array()
			for j2 in 13:
				var sj2: float = float(j2) / 12.0 * 0.5 * (1.0 - r)
				var sv: float = sj2 if side == 0 else 1.0 - sj2
				pts2.append(f.lerp(b, sv) + n * sin(sv * TAU * 2.0 - _t * 14.0) * 3.0 * sin(sv * PI) * (1.0 + r) + lift * sin(sv * PI) * 0.6)
			c.draw_polyline(pts2, Color(G_PINK, 0.45 * a), 4.0)
			c.draw_polyline(pts2, Color(G_LIGHT, a), 1.0)
	var sk: float = 1.0 - (_t - snap_t) / 0.16
	if sk > 0.0:
		_star(c, (f + b) * 0.5 + lift * 0.6, 4.0 * sk, Color.WHITE, G_PINK)
	for i3 in 4:
		var lt2: float = _t - snap_t - 0.05
		if lt2 <= 0.0 or lt2 >= 0.6:
			continue
		var pa2: float = _band(1.0 - lt2 / 0.6)
		var w2: Dictionary = _list_a[i3]
		var pos3: Vector2 = b + Vector2(float(w2["vx"]) * lt2 * 1.4, -lt2 * 30.0 + 90.0 * lt2 * lt2)
		_petal(c, pos3, float(w2["rot"]) + lt2 * 8.0, 2.6, Color(G_MID, pa2), Color(G_OUT, pa2))


# ==================================================================================================== 3) GONCA KÖK GÖÇÜ (0,6 sn gömülme -> ışınlanma -> 0,45 sn yükselme)
func _setup_blink() -> void:
	art = 1.6
	_from = global_position
	_to = Vector2(data.get("to", global_position))
	_warn = float(data.get("sink", 0.6))
	_life = _warn + 1.0
	_anchor = (_from + _to) * 0.5
	var half := Vector2(absf(_to.x - _from.x) * 0.5 + 80.0, absf(_to.y - _from.y) * 0.5 + 90.0)
	_ground = _make_layer(0, half, true)
	_top = _make_layer(1, half, false, 6)
	for i in 8:
		_list_a.append({"a": TAU * float(i) / 8.0 + _rng.randf_range(-0.2, 0.2), "ph": _rng.randf() * TAU, "len": _rng.randf_range(0.7, 1.0)})
	## seam (yeraltı yolu) titreşim ofsetleri
	for i2 in 40:
		_list_b.append(_rng.randf_range(-1.4, 1.4))


func _clods(at: Vector2, n: int, power: float, kind: int) -> void:
	for i in n:
		var a: float = -PI * 0.5 + _rng.randf_range(-1.1, 1.1)
		var v: float = _rng.randf_range(40.0, 75.0) * power
		_list_c.append({"p": at + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-3.0, 3.0)), "v": Vector2(cos(a) * v * 0.8, sin(a) * v),
				"t": 0.0, "life": _rng.randf_range(0.45, 0.65), "s": _rng.randf_range(1.6, 2.8), "rot": _rng.randf() * TAU, "k": kind,
				"floor": at.y + _rng.randf_range(-2.0, 6.0)})


func _tick_particles(delta: float) -> void:
	if effect == "blink":
		if variant == "A":
			if _list_c.is_empty() and _t >= _warn:
				_clods(_A(_from), 6, 0.8, 0)
				_clods(_A(_to), 9, 1.1, 0)
				_list_c.append({"marker": true})
		else:
			if _list_c.is_empty() and _t >= _warn:
				_list_c.append({"marker": true})
	for p: Dictionary in _list_c:
		if p.has("marker"):
			continue
		p["t"] = float(p["t"]) + delta
		var v: Vector2 = p["v"]
		v.y += 260.0 * delta
		p["v"] = v
		var pos: Vector2 = Vector2(p["p"]) + v * delta
		if pos.y > float(p["floor"]) and v.y > 0.0:
			pos.y = float(p["floor"])
			p["v"] = Vector2(v.x * 0.4, -v.y * 0.25)
		p["p"] = pos
		p["rot"] = float(p["rot"]) + delta * 6.0


func _paint_blink(c: CanvasItem, layer_id: int) -> void:
	var o: Vector2 = _A(_from)
	var d: Vector2 = _A(_to)
	var ks: float = clampf(_t / _warn, 0.0, 1.0)
	var after: float = _t - _warn
	if variant == "A":
		if layer_id == 0:
			## kaynak: çatlaklar + toprağa açılan çukur (göçte kapanır)
			var hole: float = ks if after < 0.0 else 1.0 - clampf(after / 0.35, 0.0, 1.0)
			if hole > 0.0:
				var ca: float = _band(hole)
				for r: Dictionary in _list_a:
					var dv := Vector2.from_angle(r["a"])
					var ln: float = (5.0 + 15.0 * _eo(ks)) * float(r["len"])
					var p0: Vector2 = o + Vector2(dv.x, dv.y * 0.6) * 6.0
					var p1: Vector2 = o + Vector2(dv.x, dv.y * 0.6) * (6.0 + ln * 0.5) + Vector2(-dv.y, dv.x) * 1.5
					var p2: Vector2 = o + Vector2(dv.x, dv.y * 0.6) * (6.0 + ln)
					c.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(DIRT_D, 0.85 * ca), 1.0)
					c.draw_polyline(PackedVector2Array([p0 + Vector2(0, 1), p1 + Vector2(0, 1), p2 + Vector2(0, 1)]), Color(DIRT_L, 0.5 * ca), 1.0)
				var rx: float = 4.0 + 13.0 * hole
				_ellipse_fill(c, o + Vector2(0, 2), rx + 1.0, (rx + 1.0) * 0.5, Color(DIRT, 0.9))
				_ellipse_fill(c, o + Vector2(0, 2.5), rx, rx * 0.45, Color(DIRT_D, 0.95))
			## hedef: Filiz'in çevresine yayılan kökler (nereye göçeceği okunur)
			var mk: float = _eo(ks)
			var ma: float = 1.0 if after < 0.0 else _band(1.0 - after / 0.5)
			if ma > 0.0:
				for i in 6:
					var aa: float = TAU * float(i) / 6.0 + 0.3
					_root(c, d + Vector2(cos(aa), sin(aa) * 0.6) * 3.0, aa, float(i), 4.0 + 13.0 * mk, ma, 1.0)
			## yeraltı yolu: kaynaktan hedefe ilerleyen toprak dikişi + kabarık uç
			var kb: float = clampf((_t - _warn * 0.35) / (_warn * 0.65), 0.0, 1.0)
			var sa: float = 1.0 if after < 0.3 else _band(1.0 - (after - 0.3) / 0.3)
			if kb > 0.0 and sa > 0.0:
				var dv2: Vector2 = d - o
				var nrm: Vector2 = Vector2(-dv2.y, dv2.x).normalized()
				var pts := PackedVector2Array()
				var steps: int = int(clampf(dv2.length() / 4.0, 4.0, 39.0))
				for j in steps + 1:
					var sj: float = float(j) / float(steps)
					if sj > kb:
						break
					pts.append(o.lerp(d, sj) + nrm * float(_list_b[j % _list_b.size()]))
				if pts.size() >= 2:
					c.draw_polyline(pts, Color(DIRT_D, 0.8 * sa), 1.0)
					var pts_hi := PackedVector2Array()
					for q in pts:
						pts_hi.append(q + Vector2(0, 1))
					c.draw_polyline(pts_hi, Color(DIRT_L, 0.45 * sa), 1.0)
				if after < 0.0:
					var hp: Vector2 = o.lerp(d, kb)
					_ellipse_fill(c, hp, 4.0, 2.2, Color(DIRT_L, 0.9))
					_ellipse_fill(c, hp + Vector2(0, 1), 3.0, 1.4, Color(DIRT, 0.9))
			## hedefte toprak tozu halkası
			var ke: float = after / 0.45
			if ke > 0.0 and ke < 1.0:
				for i2 in 7:
					var a2: float = TAU * float(i2) / 7.0
					var pp: Vector2 = d + Vector2(cos(a2), sin(a2) * 0.55) * (8.0 + 16.0 * _eo(ke))
					_puff(c, pp, 4.0 * (1.0 - ke) + 1.2, DIRT_L, 0.7 * _band(1.0 - ke), Color(0.68, 0.56, 0.40))
			return
		## üst: hedefte kökler fışkırır + iki yerde toprak topakları
		var ke2: float = after / 0.5
		if ke2 > 0.0 and ke2 < 1.0:
			var h: float = 24.0 * _eo(ke2 / 0.35) * (1.0 - clampf((ke2 - 0.55) / 0.45, 0.0, 1.0))
			for i3 in 5:
				var aa2: float = TAU * float(i3) / 5.0 + 0.5
				var base: Vector2 = d + Vector2(cos(aa2) * 13.0, sin(aa2) * 7.0)
				var pts3 := PackedVector2Array()
				for j3 in 9:
					var sj3: float = float(j3) / 8.0
					pts3.append(base + Vector2(sin(sj3 * 2.4 + float(i3)) * 3.0 * sj3 + cos(aa2) * sj3 * 4.0, -h * sj3 * (0.7 + 0.1 * float(i3 % 3))))
				if h > 2.0:
					c.draw_polyline(pts3, G_OUT, 4.0)
					c.draw_polyline(pts3, G_MID, 2.0)
					c.draw_colored_polygon(PackedVector2Array([pts3[8] + Vector2(0, -3), pts3[8] + Vector2(-1.5, 0.5), pts3[8] + Vector2(1.5, 0.5)]), G_PINK)
		_paint_clods(c)
		return
	## ---- B: Yaprak Göçü
	if layer_id == 0:
		## hedefte dönen yaprak halkası (nereye göçeceği), kaynakta solan pembe leke
		var ma2: float = 1.0 if after < 0.0 else _band(1.0 - after / 0.4)
		if ma2 > 0.0:
			for i4 in 8:
				var a4: float = TAU * float(i4) / 8.0 + _t * 2.0
				_petal(c, d + Vector2(cos(a4) * 14.0, sin(a4) * 8.0), a4 + PI * 0.5, 2.2, Color(G_PINK, 0.75 * ma2 * _band(ks + 0.25)), Color(G_OUT, 0.75 * ma2 * _band(ks + 0.25)))
		return
	var head_o: Vector2 = o + Vector2(0, -20)
	var head_d: Vector2 = d + Vector2(0, -16)
	if after < 0.0:
		var cnt: int = 4 + int(10.0 * ks)
		for i5 in cnt:
			var a5: float = TAU * float(i5) / 14.0 + _t * 5.0
			var rr: float = 12.0 + 4.0 * sin(_t * 3.0 + float(i5))
			var y: float = -(4.0 + 22.0 * ks * float(i5 % 3 + 1) / 3.0)
			_petal(c, o + Vector2(cos(a5) * rr, sin(a5) * rr * 0.5 + y), a5 * 2.0, 2.6, G_PINK if i5 % 2 == 0 else G_MID, G_OUT)
		return
	## göç: yapraklar kavisle hedefe akar, sarmal toplanır, krem parlama
	var mid: Vector2 = (head_o + head_d) * 0.5 + Vector2(0, -34)
	for i6 in 16:
		var k6: float = clampf((after - float(i6) * 0.016) / 0.34, 0.0, 1.0)
		if k6 <= 0.0:
			_petal(c, head_o + Vector2.from_angle(float(i6)) * 8.0, float(i6), 2.6, G_PINK, G_OUT)
			continue
		if k6 >= 1.0:
			var conv: float = clampf((after - 0.34 - float(i6) * 0.016) / 0.18, 0.0, 1.0)
			if conv >= 1.0:
				continue
			var a7: float = float(i6) * 0.9 + after * 12.0
			_petal(c, head_d + Vector2(cos(a7), sin(a7) * 0.6) * 12.0 * (1.0 - conv), a7, 2.6 * (1.0 - conv * 0.5), G_PINK if i6 % 2 == 0 else G_LIGHT, G_OUT)
			continue
		var s6: float = _ss(k6)
		var sw: Vector2 = Vector2.from_angle(float(i6) * 1.7 + s6 * 6.0) * 7.0 * sin(s6 * PI)
		var p6: Vector2 = _bez(head_o, mid, head_d, s6) + sw
		var p6b: Vector2 = _bez(head_o, mid, head_d, maxf(s6 - 0.08, 0.0)) + sw
		c.draw_line(p6b, p6, Color(G_PINK, 0.5), 1.0)
		_petal(c, p6, float(i6) + after * 10.0, 2.6, G_PINK if i6 % 2 == 0 else G_LIGHT, G_OUT)
	var fl: float = 1.0 - absf(after - 0.5) / 0.12
	if fl > 0.0:
		_star(c, head_d, 6.0 * fl, Color.WHITE, G_PINK)
		c.draw_arc(head_d, 6.0 + 10.0 * (1.0 - fl), 0.0, TAU, 24, Color(G_PINK, _band(fl)), 2.0)


func _paint_clods(c: CanvasItem) -> void:
	for p: Dictionary in _list_c:
		if p.has("marker"):
			continue
		var t: float = float(p["t"])
		if t >= float(p["life"]):
			continue
		var a: float = _band(1.0 - t / float(p["life"]) + 0.2)
		_chunk(c, p["p"], float(p["s"]), float(p["rot"]), Color(DIRT, a), Color(DIRT_D, a), Color(DIRT_L, a))


# ==================================================================================================== 4) MEDUSA TAŞLAŞTIRAN BAKIŞ
func _setup_gaze() -> void:
	art = 2.0
	_warn = float(data.get("warn", 0.9))
	_fire = float(data.get("fire", 0.3))
	_life = _warn + _fire + 0.45
	var length: float = float(data.get("length", 760.0))
	var w_art: float = float(data.get("width", 26.0)) / art
	_R = w_art
	var maxl: float = 40.0
	for a in data.get("angles", []):
		var dv := Vector2.from_angle(float(a))
		var l: float = AbilitiesScript.clip_ray_to_walls(global_position, dv, length)
		l = AbilitiesScript.clip_ray_to_domes(get_tree(), global_position, dv, l)
		_dirs.append(dv)
		_lens.append(maxf(l, 8.0) / art)
		maxl = maxf(maxl, l)
		## çatlak: 5 sanat px'te bir yan sapma + 3 dal
		var jag: Array = []
		for j in int(l / art / 5.0) + 2:
			jag.append(_rng.randf_range(-1.6, 1.6))
		var br: Array = []
		for j2 in 3:
			br.append({"d": _rng.randf_range(0.2, 0.85), "a": _rng.randf_range(0.45, 0.8) * (1.0 if _rng.randf() < 0.5 else -1.0), "l": _rng.randf_range(4.0, 8.0)})
		var motes: Array = []
		for j3 in 5:
			motes.append({"d": _rng.randf_range(0.08, 0.95), "side": 1.0 if j3 % 2 == 0 else -1.0, "spd": _rng.randf_range(10.0, 22.0), "del": _rng.randf_range(0.0, 0.08), "rot": _rng.randf() * TAU})
		_list_a.append(jag)
		_list_b.append(br)
		_list_c.append(motes)
	_ground = _make_layer(0, Vector2(maxl + 30.0, maxl + 30.0), true)
	_top = _make_layer(1, Vector2(maxl + 30.0, maxl + 30.0), false, 8)


func _beam_poly(dv: Vector2, beam_len: float, half: float) -> PackedVector2Array:
	var n := Vector2(-dv.y, dv.x)
	var tip: float = minf(13.0, beam_len * 0.5)
	return PackedVector2Array([n * half * 0.35, dv * (beam_len - tip) + n * half, dv * beam_len, dv * (beam_len - tip) - n * half, -n * half * 0.35])


func _crack(c: CanvasItem, i: int, upto: float, a: float) -> void:
	var dv: Vector2 = _dirs[i]
	var n := Vector2(-dv.y, dv.x)
	var jag: Array = _list_a[i]
	var pts := PackedVector2Array()
	var s: float = 4.0
	var j: int = 0
	while s < upto:
		pts.append(dv * s + n * float(jag[mini(j, jag.size() - 1)]))
		s += 5.0
		j += 1
	pts.append(dv * upto + n * float(jag[mini(j, jag.size() - 1)]))
	if pts.size() < 2:
		return
	var hi := PackedVector2Array()
	for q in pts:
		hi.append(q + Vector2(0, 1))
	c.draw_polyline(hi, Color(S_HI, 0.55 * a), 1.0)
	c.draw_polyline(pts, Color(S_D, 0.9 * a), 1.0)
	for b: Dictionary in _list_b[i]:
		var bd: float = float(b["d"]) * float(_lens[i])
		if bd > upto:
			continue
		var p0: Vector2 = dv * bd
		var bdir: Vector2 = dv.rotated(float(b["a"]))
		c.draw_line(p0, p0 + bdir * float(b["l"]), Color(S_D, 0.8 * a), 1.0)


func _paint_gaze(c: CanvasItem, layer_id: int) -> void:
	var ws: float = _R * 0.5
	var fire_t: float = _t - _warn
	if layer_id == 0:
		if fire_t < 0.0:
			var k: float = _t / _warn
			for i in _dirs.size():
				c.draw_colored_polygon(_beam_poly(_dirs[i], _lens[i], ws), Color(S_M if variant == "A" else M_DEEP, 0.06 + 0.10 * _band(k)))
				if variant == "A":
					_crack(c, i, float(_lens[i]) * _eo(k), 1.0)
			return
		var fa: float = _band(1.0 - fire_t / (_fire + 0.45))
		for i2 in _dirs.size():
			if variant == "A":
				c.draw_colored_polygon(_beam_poly(_dirs[i2], _lens[i2], ws + 1.0), Color(S_L, 0.32 * fa))
				_crack(c, i2, _lens[i2], fa)
			else:
				c.draw_colored_polygon(_beam_poly(_dirs[i2], _lens[i2], ws), Color(M_DEEP, 0.14 * fa))
		return
	## üst
	if fire_t < 0.0:
		var k2: float = _t / _warn
		var rail_a: float = 0.3 + 0.35 * _band(0.5 + 0.5 * sin(_t * 16.0))
		for i3 in _dirs.size():
			var dv: Vector2 = _dirs[i3]
			var l: float = _lens[i3]
			var n: Vector2 = Vector2(-dv.y, dv.x) * ws
			if variant == "A":
				c.draw_line(n * 0.3, dv * l + n, Color(M_LIGHT, rail_a), 1.0)
				c.draw_line(-n * 0.3, dv * l - n, Color(M_LIGHT, rail_a), 1.0)
			else:
				c.draw_line(n * 0.3, dv * l + n, Color(M_LIGHT, rail_a * 0.6), 1.0)
				c.draw_line(-n * 0.3, dv * l - n, Color(M_LIGHT, rail_a * 0.6), 1.0)
				## ışın yolunda süzülen ışık yılanı
				var head_d: float = l * _eo(k2)
				var pts := PackedVector2Array()
				var s: float = maxf(0.0, head_d - 46.0)
				while s <= head_d:
					pts.append(dv * s + n.normalized() * sin(s * 0.22 - _t * 12.0) * ws * 0.45)
					s += 2.0
				if pts.size() >= 2:
					c.draw_polyline(pts, M_OUT, 4.0)
					c.draw_polyline(pts, M_LIGHT, 2.0)
					var hp: Vector2 = pts[pts.size() - 1]
					_poly_ol(c, PackedVector2Array([hp + dv * 3.0, hp + n.normalized() * 2.0, hp - dv * 1.5, hp - n.normalized() * 2.0]), M_LIGHT, M_OUT)
		## gözler parlıyor
		for ex: float in [-2.0, 2.0]:
			_star(c, Vector2(ex, 0.0), 1.0 + 2.5 * k2, M_CREAM, M_LIGHT)
		return
	var f: float = clampf(fire_t / _fire, 0.0, 1.0)
	if fire_t < _fire:
		var fa2: float = _band(1.0 - f * 0.75)
		for i4 in _dirs.size():
			var dv2: Vector2 = _dirs[i4]
			var l2: float = _lens[i4]
			c.draw_colored_polygon(_beam_poly(dv2, l2, ws + 1.5), Color(M_OUT, 0.6 * fa2))
			c.draw_colored_polygon(_beam_poly(dv2, l2, ws), Color(M_MID, 0.92 * fa2))
			c.draw_colored_polygon(_beam_poly(dv2, l2, ws * 0.48), Color(M_LIGHT, 0.95 * fa2))
			if f < 0.45:
				c.draw_colored_polygon(_beam_poly(dv2, l2, ws * 0.2), M_CREAM)
			if variant == "B":
				var n2: Vector2 = Vector2(-dv2.y, dv2.x)
				for strand in 2:
					var pts2 := PackedVector2Array()
					var s2: float = 3.0
					while s2 < l2 - 10.0:
						pts2.append(dv2 * s2 + n2 * sin(s2 * 0.18 + _t * 40.0 + float(strand) * PI) * ws * 0.5)
						s2 += 2.0
					if pts2.size() >= 2:
						c.draw_polyline(pts2, M_CREAM if strand == 0 else M_DEEP, 1.0)
				## uçta iki diş
				var tip: Vector2 = dv2 * l2
				for sd: float in [-1.0, 1.0]:
					var root: Vector2 = tip - dv2 * 9.0 + n2 * ws * 0.9 * sd
					c.draw_colored_polygon(PackedVector2Array([root, root + dv2 * 7.0 - n2 * sd * 2.0, root - n2 * sd * 2.0]), M_CREAM)
				for j4 in 3:
					var sk: float = fmod(f * 1.6 + float(j4) / 3.0, 1.0)
					_star(c, dv2 * l2 * sk, 2.0, Color.WHITE, M_LIGHT)
		for ex2: float in [-2.0, 2.0]:
			_star(c, Vector2(ex2, 0.0), 5.0 * (1.0 - f) + 1.0, Color.WHITE, M_CREAM)
	if variant == "A":
		## taş kırıntıları ışın kenarlarından savrulur
		for i5 in _dirs.size():
			var dv3: Vector2 = _dirs[i5]
			var n3: Vector2 = Vector2(-dv3.y, dv3.x)
			for m: Dictionary in _list_c[i5]:
				var le: float = fire_t - float(m["del"])
				if le <= 0.0 or le >= 0.55:
					continue
				var ma: float = _band(1.0 - le / 0.55)
				var pos: Vector2 = dv3 * float(m["d"]) * float(_lens[i5]) + n3 * float(m["side"]) * (ws + float(m["spd"]) * le) + Vector2(0, 30.0 * le * le)
				_chunk(c, pos, 1.6, float(m["rot"]) + le * 5.0, Color(S_L, ma), Color(S_D, ma), Color(S_HI, ma))


# ==================================================================================================== 5) MEDUSA YILAN KIRBACI
func _setup_snake() -> void:
	art = 2.0
	_warn = float(data.get("hit_at", 0.38))
	_R = float(data.get("range", 170.0)) / art
	_aim = Vector2(data.get("dir", Vector2.DOWN)).angle()
	_fire = deg_to_rad(float(data.get("cone", 80.0))) * 0.5
	_life = _warn + 0.55
	for i in 6:
		_list_a.append({"i": i % 3, "vx": _rng.randf_range(55.0, 90.0), "lat": _rng.randf_range(-25.0, 25.0), "del": _rng.randf_range(0.0, 0.06)})
	for i2 in 5:
		_list_b.append({"off": (float(i2) / 4.0 - 0.5) * 1.6 * _fire, "ex": _rng.randf_range(0.85, 1.0), "del": float(i2) * 0.02})
	_ground = _make_layer(0, Vector2(_R + 20.0, _R + 20.0) * art, true)
	_top = _make_layer(1, Vector2(_R + 24.0, _R + 30.0) * art, false, 7)


func _paint_snake(c: CanvasItem, layer_id: int) -> void:
	var e: float = _t - _warn
	if layer_id == 0:
		## koni uyarısı (iki varyantta aynı): düz bant dolgu + ince kenar
		var a: float = 1.0 if e < 0.0 else _band(1.0 - e / 0.15)
		if a <= 0.0:
			return
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		var pts := PackedVector2Array([Vector2.ZERO])
		for j in 15:
			pts.append(Vector2.from_angle(_aim - _fire + 2.0 * _fire * float(j) / 14.0) * _R)
		c.draw_colored_polygon(pts, Color(M_DEEP, (0.07 + 0.09 * _band(k)) * a))
		var rim := pts.duplicate()
		rim.append(Vector2.ZERO)
		c.draw_polyline(rim, Color(M_LIGHT, (0.35 + 0.3 * _band(0.5 + 0.5 * sin(_t * 20.0))) * a), 1.0)
		return
	var head := Vector2(0.0, -15.0)
	if variant == "A":
		for i in 3:
			var off: float = [-0.42, 0.0, 0.42][i] * _fire
			var le: float = e + 0.12 - float(i) * 0.025
			if le <= 0.0:
				continue
			var ext: float = _eo(le / 0.14) * (1.0 - clampf((le - 0.26) / 0.14, 0.0, 1.0))
			if ext <= 0.03:
				continue
			var ang: float = _aim + off + sin(le * 10.0 + float(i)) * 0.08
			var dv := Vector2.from_angle(ang)
			var nv := Vector2(-dv.y, dv.x)
			var base: Vector2 = head + Vector2(float(i - 1) * 3.0, 0.0)
			var tip: Vector2 = dv * _R * ext + Vector2(0, -4.0)
			var body := PackedVector2Array()
			for j2 in 15:
				var s: float = float(j2) / 14.0
				body.append(base.lerp(tip, s) + nv * sin(s * PI * 3.0 - le * 26.0 + float(i)) * 5.0 * sin(s * PI) )
			## gövde: saçtan çıkan ince boyun -> başa doğru kalınlaşır; sırtında koyu bantlar
			for j2b in range(1, body.size()):
				var tw: float = 1.0 + 2.6 * float(j2b) / 14.0
				c.draw_line(body[j2b - 1], body[j2b], M_OUT, tw + 2.0)
			for j2c in range(1, body.size()):
				var tw2: float = 1.0 + 2.6 * float(j2c) / 14.0
				c.draw_line(body[j2c - 1], body[j2c], M_DEEP if j2c % 3 == 0 else M_MID, tw2)
			for j3 in range(4, 14, 2):
				_dot(c, body[j3] + Vector2(0, -1), M_LIGHT)
			var hdir: Vector2 = (body[14] - body[12]).normalized()
			var hn := Vector2(-hdir.y, hdir.x)
			var hp: Vector2 = body[14]
			var jaw: float = 0.35 + 0.35 * clampf(le / 0.12, 0.0, 1.0)
			## üst ve alt çene (ağız açık)
			_poly_ol(c, PackedVector2Array([hp - hdir * 1.5 + hn * 3.2, hp + hdir * 6.0 + hn * (1.0 + jaw * 2.0), hp + hdir * 2.0, hp - hdir * 1.5]), M_MID, M_OUT)
			_poly_ol(c, PackedVector2Array([hp - hdir * 1.5 - hn * 3.2, hp + hdir * 6.0 - hn * (1.0 + jaw * 2.0), hp + hdir * 2.0, hp - hdir * 1.5]), M_DEEP, M_OUT)
			_dot(c, hp + hn * 1.6 + hdir * 1.0, M_GOLD)
			_dot(c, hp - hn * 1.6 + hdir * 1.0, M_GOLD)
			c.draw_line(hp + hdir * 4.0 + hn * 1.2, hp + hdir * 5.0 + hn * 0.2, M_CREAM, 1.0)
			c.draw_line(hp + hdir * 4.0 - hn * 1.2, hp + hdir * 5.0 - hn * 0.2, M_CREAM, 1.0)
		## isabet hilali
		if e >= 0.0 and e < 0.24:
			var gap: float = clampf((e - 0.1) / 0.14, 0.0, 1.0)
			var sa: float = _band(1.0 - e / 0.24)
			var r: float = _R * (0.72 + 0.1 * _eo(e / 0.1))
			var a0: float = _aim - _fire * (1.0 - gap * 0.5)
			var a1: float = _aim + _fire * (1.0 - gap * 0.5)
			c.draw_arc(Vector2.ZERO, r, a0, a1, 24, Color(M_OUT, 0.7 * sa), 5.0)
			c.draw_arc(Vector2.ZERO, r, a0, a1, 24, Color(M_LIGHT, sa), 3.0)
			c.draw_arc(Vector2.ZERO, r - 1.0, a0 + 0.15, a1 - 0.15, 20, Color(M_CREAM, sa), 1.0)
		## zehir damlaları
		for dd: Dictionary in _list_a:
			var lt: float = e - float(dd["del"])
			if lt <= 0.0 or lt >= 0.38:
				continue
			var off2: float = [-0.42, 0.0, 0.42][int(dd["i"])] * _fire
			var dv2 := Vector2.from_angle(_aim + off2)
			var p: Vector2 = dv2 * _R * 0.9 + Vector2(0, -4) + dv2 * float(dd["vx"]) * lt + Vector2(-dv2.y, dv2.x) * float(dd["lat"]) * lt + Vector2(0, 110.0 * lt * lt)
			var pa: float = _band(1.0 - lt / 0.38)
			c.draw_circle(p, 2.5, Color(V_D, pa))
			c.draw_circle(p, 1.5, Color(V_L, pa))
		return
	## B: Zehir Tükürüğü - 5 zehir oku koni boyunca, uçta temiz zehir topakları
	for v: Dictionary in _list_b:
		var le2: float = e + 0.08 - float(v["del"])
		if le2 <= 0.0:
			continue
		var dv3 := Vector2.from_angle(_aim + float(v["off"]))
		var end: Vector2 = dv3 * _R * float(v["ex"])
		var fly: float = clampf(le2 / 0.14, 0.0, 1.0)
		if fly < 1.0:
			var p2: Vector2 = head.lerp(end, _eo(fly))
			var tail: Vector2 = p2 - (end - head).normalized() * 14.0
			c.draw_line(tail, p2, Color(V_M, 0.7), 3.0)
			c.draw_line(tail.lerp(p2, 0.5), p2, V_L, 1.0)
			c.draw_circle(p2, 3.5, V_D)
			c.draw_circle(p2, 2.5, V_M)
			_dot(c, p2 + Vector2(-1, -1), M_CREAM)
		else:
			var sp: float = (le2 - 0.14) / 0.34
			if sp >= 1.0:
				continue
			var pa2: float = _band(1.0 - sp)
			for j5 in 3:
				var po: Vector2 = end + Vector2.from_angle(float(j5) * 2.1 + float(v["off"]) * 3.0) * (2.0 + 5.0 * _eo(sp))
				_puff(c, po, (4.5 - float(j5)) * (1.0 - sp * 0.6), V_M, 0.75 * pa2, V_L)
			for j6 in 3:
				var dj: Vector2 = Vector2.from_angle(_aim + float(v["off"]) + (float(j6) - 1.0) * 0.9)
				var pd: Vector2 = end + dj * 16.0 * sp + Vector2(0, -10.0 * sp + 30.0 * sp * sp)
				_dot(c, pd, Color(V_L, pa2))
				_dot(c, pd + Vector2(1, 0), Color(V_D, pa2))
	if e >= -0.02 and e < 0.2:
		var sa2: float = _band(1.0 - e / 0.2)
		var r2: float = _R * 0.5
		c.draw_arc(Vector2.ZERO, r2, _aim - _fire * 0.9, _aim + _fire * 0.9, 20, Color(M_OUT, 0.7 * sa2), 4.0)
		c.draw_arc(Vector2.ZERO, r2, _aim - _fire * 0.9, _aim + _fire * 0.9, 20, Color(V_L, sa2), 2.0)


# ==================================================================================================== 6) MEDUSA KUM SÜZÜLÜŞÜ
func _setup_dash() -> void:
	art = 2.0
	_warn = float(data.get("windup", 0.35))
	_life = float(data.get("life", 2.4))
	_ground = _make_layer(0, Vector2(560.0, 300.0), true)
	_top = _make_layer(1, Vector2(560.0, 300.0), false, 6)


func _tail() -> Vector2:
	if source != null and is_instance_valid(source):
		return source.global_position + Vector2(0.0, 6.0)
	return _anchor


func _tick_dash(delta: float) -> void:
	var p: Vector2 = _tail()
	var moving: bool = false
	if not _hist.is_empty():
		var last: Dictionary = _hist[_hist.size() - 1]
		moving = p.distance_to(last["p"]) / maxf(delta, 0.001) > 140.0
	_hist.append({"p": p, "t": _t, "m": moving})
	while _hist.size() > 2 and _t - float(_hist[0]["t"]) > 1.2:
		_hist.pop_front()
	## kum çizikleri / çakıllar
	if moving:
		var dv: Vector2 = (p - Vector2(_hist[_hist.size() - 2]["p"])).normalized()
		var n := Vector2(-dv.y, dv.x)
		for i in 2:
			var sd: float = 1.0 if _rng.randf() < 0.5 else -1.0
			var v: Vector2 = (-dv * _rng.randf_range(60.0, 110.0) + n * sd * _rng.randf_range(40.0, 90.0))
			_list_a.append({"p": p + n * sd * 6.0, "v": v, "t": 0.0, "life": _rng.randf_range(0.18, 0.3), "peb": _rng.randf() < 0.25, "vy": -_rng.randf_range(20.0, 50.0)})
	for s: Dictionary in _list_a:
		s["t"] = float(s["t"]) + delta
		s["p"] = Vector2(s["p"]) + Vector2(s["v"]) * delta
		s["v"] = Vector2(s["v"]) * (1.0 - 3.0 * delta)
	while not _list_a.is_empty() and float(_list_a[0]["t"]) > float(_list_a[0]["life"]):
		_list_a.pop_front()


func _paint_dash(c: CanvasItem, layer_id: int) -> void:
	var tail: Vector2 = _A(_tail())
	## hazırlık: kuyruğun çevresinde dönen kum şeritleri
	if _t < _warn and layer_id == 0:
		var k: float = _t / _warn
		for i in 3:
			var r: float = 9.0 + float(i) * 3.5
			var a0: float = _t * (14.0 if i % 2 == 0 else -11.0) + float(i) * 2.0
			var pts := PackedVector2Array()
			for j in 10:
				var aa: float = a0 + 1.7 * float(j) / 9.0
				pts.append(tail + Vector2(cos(aa) * r, sin(aa) * r * 0.5) + Vector2(0, sin(aa * 3.0) * 0.8))
			c.draw_polyline(pts, Color(SA_L if i != 1 else SA_M, 0.5 + 0.4 * _band(k)), 1.0)
	if variant == "A":
		if layer_id != 0:
			return
		## kum yılanları: 4 ince dalgalı şerit, yaşlandıkça açılır ve söner
		var lats: Array = [-6.0, -2.5, 2.5, 6.0]
		for lane in 4:
			var col: Color = SA_L if lane % 2 == 0 else SA_M
			var dist: float = 0.0
			for j2 in range(1, _hist.size()):
				var h0: Dictionary = _hist[j2 - 1]
				var h1: Dictionary = _hist[j2]
				if not bool(h1["m"]):
					continue
				var age: float = _t - float(h1["t"])
				if age > 0.75:
					continue
				var p0: Vector2 = _A(h0["p"])
				var p1: Vector2 = _A(h1["p"])
				var seg: Vector2 = p1 - p0
				if seg.length() < 0.01:
					continue
				var n2: Vector2 = Vector2(-seg.y, seg.x).normalized()
				dist += seg.length()
				var spread: float = float(lats[lane]) * (0.6 + age * 0.9)
				var w0: float = sin(dist * 0.12 + float(lane) * 1.7 + _t * 6.0) * 1.6
				var w1: float = sin((dist + seg.length()) * 0.12 + float(lane) * 1.7 + _t * 6.0) * 1.6
				var aa2: float = _band(1.0 - age / 0.75)
				var q0: Vector2 = p0 + n2 * (spread + w0)
				var q1: Vector2 = p1 + n2 * (spread + w1)
				c.draw_line(q0, q1, Color(SA_D, 0.85 * aa2), 1.0) ## kumun üstünde okunsun: koyu gölge çizgisi + üstünde açık sırt
				c.draw_line(q0 + Vector2(0, -1), q1 + Vector2(0, -1), Color(col, aa2), 1.0)
		## V iz + savrulan çizikler
		if _hist.size() >= 2 and bool(_hist[_hist.size() - 1]["m"]):
			var dv: Vector2 = (Vector2(_hist[_hist.size() - 1]["p"]) - Vector2(_hist[_hist.size() - 2]["p"])).normalized()
			for sd: float in [-1.0, 1.0]:
				var back: Vector2 = (-dv).rotated(0.45 * sd)
				c.draw_line(tail + back * 3.0, tail + back * 16.0, SA_D, 1.0)
				c.draw_line(tail + back * 3.0 + Vector2(0, -1), tail + back * 16.0 + Vector2(0, -1), SA_L, 1.0)
		for s: Dictionary in _list_a:
			var sa: float = _band(1.0 - float(s["t"]) / float(s["life"]))
			var sp: Vector2 = _A(s["p"])
			var sv: Vector2 = Vector2(s["v"]).normalized()
			c.draw_line(sp - sv * 5.0, sp, Color(SA_D, sa), 1.0)
			_dot(c, sp, Color(SA_L, sa))
		return
	## B: Kum Dalgası - iki saban izi + önünde kabaran kum hilali (üst katman: kuyruğu örter) + seken çakıllar
	if layer_id == 0:
		for sd2: float in [-5.0, 5.0]:
			for j3 in range(1, _hist.size()):
				var g0: Dictionary = _hist[j3 - 1]
				var g1: Dictionary = _hist[j3]
				if not bool(g1["m"]):
					continue
				var age2: float = _t - float(g1["t"])
				if age2 > 0.9:
					continue
				var q0: Vector2 = _A(g0["p"])
				var q1: Vector2 = _A(g1["p"])
				var sg: Vector2 = q1 - q0
				if sg.length() < 0.01:
					continue
				var n3: Vector2 = Vector2(-sg.y, sg.x).normalized()
				var ga: float = _band(1.0 - age2 / 0.9)
				c.draw_line(q0 + n3 * sd2, q1 + n3 * sd2, Color(SA_D, ga), 2.0)
				c.draw_line(q0 + n3 * sd2 + Vector2(0, -1.5), q1 + n3 * sd2 + Vector2(0, -1.5), Color(SA_L, ga), 1.0)
			pass
		for s2: Dictionary in _list_a:
			if not bool(s2["peb"]):
				continue
			var lt: float = float(s2["t"])
			var pp: Vector2 = _A(s2["p"]) + Vector2(0, float(s2["vy"]) * lt + 260.0 * lt * lt) / art
			_chunk(c, pp, 1.3, lt * 9.0, SA_M, SA_D, SA_L)
		return
	if _hist.size() >= 2 and bool(_hist[_hist.size() - 1]["m"]):
		var dv2: Vector2 = (Vector2(_hist[_hist.size() - 1]["p"]) - Vector2(_hist[_hist.size() - 2]["p"])).normalized()
		var ang: float = dv2.angle()
		## önde kabaran kum hilali: dış yay önde kalın, yanlara incelir (dik duran oval gibi okunmasın)
		var wob: float = 0.5 + 0.5 * sin(_t * 30.0)
		_ellipse_fill(c, tail + Vector2(3.0, 1.0).rotated(ang), 9.0, 5.0, Color(SA_D, 0.35))
		var pts2 := PackedVector2Array()
		for j4 in 11:
			var a4: float = -1.45 + 2.9 * float(j4) / 10.0
			pts2.append(tail + Vector2(cos(a4) * (10.0 + wob) + 2.0, sin(a4) * 9.0).rotated(ang))
		for j5 in 11:
			var a5: float = 1.45 - 2.9 * float(j5) / 10.0
			pts2.append(tail + Vector2(cos(a5) * 5.0 + 1.0, sin(a5) * 8.0).rotated(ang))
		_poly_ol(c, pts2, SA_M, SA_D)
		var crest := PackedVector2Array()
		for j6 in 9:
			var a6: float = -1.2 + 2.4 * float(j6) / 8.0
			crest.append(tail + Vector2(cos(a6) * (9.0 + wob) + 2.0, sin(a6) * 7.5).rotated(ang))
		c.draw_polyline(crest, SA_L, 1.0)


# ==================================================================================================== 7) TAŞLAŞMA (oyuncu): kabuk ayaktan başa yürür, sonda çatlar ve parçalanır
func _setup_petrify() -> void:
	art = 1.0
	_fire = float(data.get("duration", 2.0))
	_life = _fire + 0.6
	_follow = target
	_ground = _make_layer(0, Vector2(40.0, 40.0), true)
	_top = _make_layer(1, Vector2(40.0, 44.0), false, 6)
	for i in 3:
		var pts: Array = []
		var p := Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-10.0, 4.0))
		var dv := Vector2.from_angle(_rng.randf_range(0.6, 2.5))
		for j in 6:
			pts.append(p)
			p += dv * 2.2 + Vector2(_rng.randf_range(-1.2, 1.2), 0.0)
		_list_a.append(pts)
	for i2 in 11:
		var a: float = -PI * 0.5 + _rng.randf_range(-1.5, 1.5)
		_list_b.append({"p": Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-13.0, 9.0)), "v": Vector2(cos(a) * _rng.randf_range(25.0, 50.0), sin(a) * _rng.randf_range(30.0, 60.0)),
				"s": _rng.randf_range(1.2, 2.4), "rot": _rng.randf() * TAU, "floor": _rng.randf_range(12.0, 16.0)})


func _tick_petrify() -> void:
	if (_petrify_fx == null or not is_instance_valid(_petrify_fx)) and target != null and is_instance_valid(target):
		for ch in target.get_children():
			var sc: Script = ch.get_script()
			if sc != null and sc.resource_path == "res://scripts/fx_petrify.gd" and int(ch.get("mode")) == 0:
				_petrify_fx = ch
	if _petrify_fx == null or not is_instance_valid(_petrify_fx):
		return
	var k: float = _t / 0.28
	if k >= 1.0:
		return
	var src: AnimatedSprite2D = _petrify_fx.get("_src")
	var mat: ShaderMaterial = _petrify_fx.get("_mat")
	if src == null or mat == null or src.sprite_frames == null:
		return
	var tex: Texture2D = src.sprite_frames.get_frame_texture(src.animation, src.frame)
	if tex == null:
		return
	var h: float = float(tex.get_height())
	var top: float = src.offset.y - (h * 0.5 if src.centered else 0.0)
	mat.set_shader_parameter("y_cut", top + h * (1.0 - _eo(k)))


func _paint_petrify(c: CanvasItem, layer_id: int) -> void:
	var feet := Vector2(0.0, 14.0)
	if layer_id == 0:
		var k: float = _t / 0.4
		if k < 1.0:
			for i in 6:
				var a: float = TAU * float(i) / 6.0
				_puff(c, feet + Vector2(cos(a) * (5.0 + 8.0 * _eo(k)), sin(a) * (2.5 + 4.0 * _eo(k))), 3.0 * (1.0 - k) + 1.0, S_M, 0.7 * _band(1.0 - k), S_L)
		var e: float = _t - _fire
		if e > 0.0 and e < 0.45:
			var ke: float = e / 0.45
			for i2 in 7:
				var a2: float = TAU * float(i2) / 7.0 + 0.3
				_puff(c, feet + Vector2(cos(a2) * (6.0 + 10.0 * _eo(ke)), sin(a2) * (3.0 + 5.0 * _eo(ke))), 3.5 * (1.0 - ke) + 1.0, S_M, 0.75 * _band(1.0 - ke), S_L)
		return
	## çatlaklar (süre sonuna doğru)
	var ck: float = (_t - _fire * 0.55) / (_fire * 0.4)
	if ck > 0.0 and _t < _fire:
		for pts: Array in _list_a:
			var n: int = clampi(int(ceilf(ck * 6.0)), 1, 6)
			var pl := PackedVector2Array()
			for j in n:
				pl.append(pts[j])
			if pl.size() >= 2:
				c.draw_polyline(pl, S_D, 1.0)
	## parçalanma
	var e2: float = _t - _fire
	if e2 > 0.0 and e2 < 0.55:
		var sa: float = _band(1.0 - e2 / 0.55 + 0.25)
		for b: Dictionary in _list_b:
			var v: Vector2 = b["v"]
			var p: Vector2 = Vector2(b["p"]) + Vector2(v.x * e2, v.y * e2 + 160.0 * e2 * e2)
			p.y = minf(p.y, float(b["floor"]))
			_chunk(c, p, float(b["s"]), float(b["rot"]) + e2 * 8.0, Color(S_M, sa), Color(S_D, sa), Color(S_HI, sa))


# ==================================================================================================== 8) ZEHİR (oyuncu): her tikte kabarcık (A) ya da buğu + kafatası (B)
func _setup_poison() -> void:
	art = 1.0
	_life = float(data.get("life", 2.3))
	_fire = float(data.get("tick", 0.5))
	_follow = target
	_top = _make_layer(1, Vector2(40.0, 62.0), false, 6)
	_warn = 0.0 ## bir sonraki tik zamanı


func _tick_poison(_delta: float) -> void:
	if _t >= _warn and _t < _life - 0.6:
		_warn += _fire
		if variant == "A":
			for i in 2:
				var sd2: float = -1.0 if i == 0 else 1.0
				_list_a.append({"x": sd2 * _rng.randf_range(5.0, 8.0), "y": _rng.randf_range(-2.0, 8.0), "t0": _t + float(i) * 0.08, "r": _rng.randf_range(1.0, 1.8), "ph": _rng.randf() * TAU})
		else:
			for sd: float in [-1.0, 1.0]:
				_list_a.append({"x": sd * _rng.randf_range(3.0, 6.0), "y": -8.0, "t0": _t, "r": 3.0, "ph": _rng.randf() * TAU})
			_list_b.append({"t0": _t})


func _paint_poison(c: CanvasItem, _layer_id: int) -> void:
	if variant == "A":
		for b: Dictionary in _list_a:
			var lt: float = _t - float(b["t0"])
			if lt < 0.0 or lt > 0.68:
				continue
			var p := Vector2(float(b["x"]) + sin(lt * 9.0 + float(b["ph"])) * 1.2, float(b["y"]) - 16.0 * lt)
			if lt > 0.6:
				c.draw_arc(p, float(b["r"]) + 1.5, 0.0, TAU, 12, Color(V_L, 0.8), 1.0)
				continue
			var r: float = float(b["r"])
			c.draw_circle(p, r + 1.0, V_D)
			c.draw_circle(p, r, V_M)
			_dot(c, p + Vector2(-r * 0.5, -r * 0.5), V_L)
		return
	for b2: Dictionary in _list_a:
		var lt2: float = _t - float(b2["t0"])
		if lt2 < 0.0 or lt2 > 0.6:
			continue
		var p2 := Vector2(float(b2["x"]) + sin(lt2 * 6.0 + float(b2["ph"])) * 1.5, float(b2["y"]) - 12.0 * lt2)
		_puff(c, p2, float(b2["r"]) * (1.0 - lt2 * 0.8) + 0.8, V_M, 0.55 * _band(1.0 - lt2 / 0.6), V_L)
	for s: Dictionary in _list_b:
		var lt3: float = _t - float(s["t0"])
		if lt3 < 0.0 or lt3 > 0.6:
			continue
		var sa: float = _band(1.0 - lt3 / 0.6 + 0.25)
		var o := Vector2(-2.0, -46.0 - 7.0 * _eo(lt3 / 0.6)) ## can barının (-31..-24) üstü
		for y in 5:
			var row: String = SKULL[y]
			for x in 5:
				if row[x] == "#":
					for oo: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
						c.draw_rect(Rect2(o + Vector2(x, y) + oo, Vector2.ONE), Color(V_D, sa))
		for y2 in 5:
			var row2: String = SKULL[y2]
			for x2 in 5:
				if row2[x2] == "#":
					c.draw_rect(Rect2(o + Vector2(x2, y2), Vector2.ONE), Color(V_L, sa))
				elif (y2 == 2 and (x2 == 1 or x2 == 3)):
					c.draw_rect(Rect2(o + Vector2(x2, y2), Vector2.ONE), Color(V_D, sa))
