class_name GibRaster
extends RefCounted
## PlayerGibs durumunu CPU'da bir Image'a raster eder (çevrimdışı pişirme aracı için; oyunda KULLANILMAZ).
## PlayerGibs._draw'ın birebir CPU karşılığı: gölgeler, gölcükler, ipler, parçalar, damlalar, ilk patlama parlaması.
## Gerekli: PlayerGibs.keep_images = true ile start() edilmiş olmalı (parça Image'ları body["imgs"]'te).


var img: Image
var origin: Vector2i
var _map := {}


func _init(size: Vector2i, org: Vector2i, blood := Color.WHITE) -> void:
	img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	origin = org
	_map = palette(blood)


## blood == WHITE -> kırmızı varsayılan (harita boş). Aksi halde kırmızı tonlar yaratığın kan rengine çevrilir.
static func palette(t: Color) -> Dictionary:
	var m := {}
	if t == Color.WHITE:
		return m
	var f := func(c: float) -> Color: return Color(minf(t.r * c, 1.0), minf(t.g * c, 1.0), minf(t.b * c, 1.0), 1.0)
	m[PlayerGibs.CUT.to_rgba32()] = f.call(0.95)
	m[PlayerGibs.BLOOD.to_rgba32()] = f.call(0.6)
	m[PlayerGibs.BLOOD_D.to_rgba32()] = f.call(0.42)
	m[PlayerGibs.BLOOD_L.to_rgba32()] = f.call(1.15)
	m[PlayerGibs.OUTLINE.to_rgba32()] = f.call(0.3)
	m[Color8(214, 70, 70).to_rgba32()] = f.call(1.1)
	m[Color8(170, 36, 46).to_rgba32()] = f.call(0.8)
	m[Color8(118, 20, 34).to_rgba32()] = f.call(0.55)
	## bağırsak / ciğer / ip / pıhtı de kan rengine döner (madde 1413: zombi kanı yeşil çıkmıyordu, bunlar kırmızı kalıyordu)
	for pair: Array in [[Color8(238, 152, 160), 1.25], [Color8(204, 100, 118), 0.92], [Color8(150, 58, 78), 0.66],
			[Color8(150, 60, 70), 0.75], [Color8(120, 40, 56), 0.55], [Color8(86, 26, 44), 0.38],
			[PlayerGibs.ROPE_LIGHT, 1.3], [PlayerGibs.ROPE_MID, 0.95], [PlayerGibs.ROPE_DARK, 0.7],
			[PlayerGibs.CLOT, 0.45], [PlayerGibs.FRESH, 0.9]]:
		m[(pair[0] as Color).to_rgba32()] = f.call(float(pair[1]))
	return m


func _mp(c: Color) -> Color:
	if _map.is_empty():
		return c
	var k: int = Color(c.r, c.g, c.b, 1.0).to_rgba32()
	if _map.has(k):
		var o: Color = _map[k]
		return Color(o.r, o.g, o.b, c.a)
	return c


func put(x: int, y: int, c: Color) -> void:
	var px: int = x + origin.x
	var py: int = y + origin.y
	if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height() or c.a <= 0.0:
		return
	if c.a >= 0.999:
		img.set_pixel(px, py, c)
		return
	var d: Color = img.get_pixel(px, py)
	var oa: float = c.a + d.a * (1.0 - c.a)
	if oa <= 0.0:
		return
	var r: float = (c.r * c.a + d.r * d.a * (1.0 - c.a)) / oa
	var g: float = (c.g * c.a + d.g * d.a * (1.0 - c.a)) / oa
	var b: float = (c.b * c.a + d.b * d.a * (1.0 - c.a)) / oa
	img.set_pixel(px, py, Color(r, g, b, oa))


func ellipse(c: Vector2, rx: int, ry: int, col: Color) -> void:
	var cc := c.round()
	if rx <= 0:
		put(int(cc.x), int(cc.y), col)
		return
	for dy in range(-ry, ry + 1):
		var k: float = 1.0 - pow(float(dy) / (float(ry) + 0.5), 2.0)
		var hw: int = int(floorf(float(rx) * sqrt(maxf(k, 0.0)) + 0.5))
		for dx in range(-hw, hw + 1):
			put(int(cc.x) + dx, int(cc.y) + dy, col)


func blit(src: Image, at: Vector2) -> void:
	var ox: int = int(at.x)
	var oy: int = int(at.y)
	for y in src.get_height():
		for x in src.get_width():
			var c: Color = src.get_pixel(x, y)
			if c.a > 0.0:
				put(ox + x, oy + y, _mp(c))


## draw_set_transform(pivot, ang) + draw_texture(tex, (-w/2, -h)) karşılığı (en yakın komşu, ters eşleme).
func blit_rotated(src: Image, pivot: Vector2, ang: float) -> void:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var rad: int = int(ceilf(sqrt(float(w * w + h * h)))) + 2
	var cs: float = cos(ang)
	var sn: float = sin(ang)
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var lx: float = float(dx) * cs + float(dy) * sn
			var ly: float = -float(dx) * sn + float(dy) * cs
			var sx: int = int(floorf(lx + float(w) * 0.5))
			var sy: int = int(floorf(ly + float(h)))
			if sx < 0 or sy < 0 or sx >= w or sy >= h:
				continue
			var c: Color = src.get_pixel(sx, sy)
			if c.a > 0.0:
				put(int(pivot.x) + dx, int(pivot.y) + dy, _mp(c))


func rope(r: Dictionary) -> void:
	var pos: PackedVector3Array = r["pos"]
	var px := {}
	var order: Array[Vector2] = []
	for i in pos.size() - 1:
		var p0 := Vector2(pos[i].x, pos[i].y - pos[i].z).round()
		var p1 := Vector2(pos[i + 1].x, pos[i + 1].y - pos[i + 1].z).round()
		var steps: int = maxi(int(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y))), 1)
		for s in steps + 1:
			var q: Vector2 = p0.lerp(p1, float(s) / float(steps)).round()
			if not px.has(q):
				px[q] = true
				order.append(q)
	var fill := {}
	for q in order:
		for o in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			fill[q + o] = true
	var edge: Color = _mp(PlayerGibs.OUTLINE)
	var drawn := {}
	for q: Vector2 in fill:
		for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var e: Vector2 = q + o
			if not fill.has(e) and not drawn.has(e):
				drawn[e] = true
				put(int(e.x), int(e.y), edge)
	for q: Vector2 in fill:
		put(int(q.x), int(q.y), _mp(PlayerGibs.ROPE_DARK if not fill.has(q + Vector2(0, 1)) else PlayerGibs.ROPE_MID))
	for k in range(0, order.size(), 3):
		put(int(order[k].x), int(order[k].y), _mp(PlayerGibs.ROPE_LIGHT))


## g'nin o anki durumunu canvas'a çizer (alfa her zaman 1: solma çalışma zamanında tween ile).
func render(g: PlayerGibs) -> void:
	var blood_d: Color = _mp(Color(PlayerGibs.BLOOD_D, 0.9))
	for dc: Dictionary in g._decals:
		if dc["max"] > 0.0:
			var r: int = int(dc["r"])
			if r >= 1:
				ellipse(dc["p"], r, maxi(int(r * 0.6), 1), blood_d)
		for dsc: Array in dc["discs"]:
			var rr: int = dsc[1]
			ellipse((dc["p"] as Vector2) + (dsc[0] as Vector2), rr, rr, blood_d)
	for b: Dictionary in g._bodies:
		if b["z"] > 0.5:
			var sz: Vector2 = b["sizes"][0]
			var rx: int = maxi(int(maxf(sz.x, sz.y) * 0.3), 1)
			ellipse(b["p"], rx, maxi(int(rx * 0.5), 1), Color(0, 0, 0, 0.2 * clampf(1.0 - b["z"] / 60.0, 0.4, 1.0)))
	for r: Dictionary in g._ropes:
		rope(r)
	var order: Array = g._bodies.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["p"].y < q["p"].y)
	for b: Dictionary in order:
		if b.has("topple") and g._t >= float(b["topple"]["delay"]):
			var tp: Dictionary = b["topple"]
			blit_rotated(b["imgs"][0], (tp["pivot"] as Vector2).round(), float(tp["ang"]))
			continue
		var q: int = posmod(int(roundf(b["rot"] / (PI * 0.5))), 4)
		var sz: Vector2 = b["sizes"][q]
		var c: Vector2 = (b["p"] as Vector2) + Vector2(0.0, -b["z"])
		blit(b["imgs"][q], (c - sz * 0.5).round())
	for d: Dictionary in g._drops:
		var hp: Vector2 = ((d["p"] as Vector2) + Vector2(0.0, -d["z"])).round()
		var vel := Vector2((d["v"] as Vector2).x, (d["v"] as Vector2).y - d["vz"])
		var tail: Vector2 = (hp - vel.normalized()).round()
		put(int(tail.x), int(tail.y), _mp(PlayerGibs.BLOOD))
		put(int(hp.x), int(hp.y), _mp(PlayerGibs.BLOOD_L))
	if g._t < 0.16:
		var k: float = g._t / 0.16
		var al: float = 0.85 if k < 0.4 else (0.5 if k < 0.7 else 0.25)
		var off: Vector2 = g._hit_dir * 3.0 if g._mode == PlayerGibs.Mode.HIT else Vector2.ZERO
		var rr: int = int(lerpf(3.0, 9.0, k))
		ellipse(Vector2(0.0, -PlayerGibs.TORSO_Z * g._k) + off, rr, rr, _mp(Color(PlayerGibs.BLOOD_L, al)))
