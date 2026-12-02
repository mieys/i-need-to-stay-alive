extends "res://scripts/soul_shop_screen.gd"

## Ruh Mağazası ORTA LİSTE prototipleri (2026-11-25, kullanıcı: "dükkanda listelenen şeylerin liste görünümü için yeni prototipler istiyorum.
## üst üste listeli görünümden hoşlanmadım. (soldaki kategori butonları hariç)"). Gerçek soul_shop_screen.gd'den TÜRER; YALNIZ orta sütun
## (`_list_column`) ezilir - sol bölümler, sağ ayrıntı, satın alma, animasyon kancaları birebir aynı. Geliştirmeler/Anahtarlar bugünkü gibi. Oyuna bağlı DEĞİL.
##   variant "now" = bugünkü satır listesi
##   "a" Yuva Izgarası   : 5 sütun çerçeveli kare yuva (ikon + fiyat), 21 silah kaydırmasız sığar
##   "b" Fiyat Rafları   : aynı fiyattakiler bir rafta (başlık = fiyat bir kez), ikonlar ahşap rafın üstünde
##   "c" İki Sütun Kart  : 2 sütun küçük kart (ikon kuyusu + ad + fiyat), adlar okunur, satır sayısı yarıya iner
##   "d" Koleksiyon Albümü: çerçevesiz 4 sütun, alınmamışlar SİLÜET (seçince açığa çıkar), üstte toplama çubuğu

const NUM_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf") ## sayı fontu (stil rehberi: 9/18/27)
const SIL_CODE := "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(0.3, 0.2, 0.12, 1.0);\nvoid fragment() {\n\tCOLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a);\n}\n"

var variant: String = "a"
var _sil_shader: Shader = null


func _list_column(items: Array) -> Control:
	if variant == "now" or _page == PAGE_UPGRADES or _page == PAGE_KEYS:
		return super(items)
	var c := _v(6)
	c.custom_minimum_size.x = COL_LIST_W
	_anim_nodes["center"] = c
	var th := _h(12)
	th.add_child(FM.lbl(_sec_title(_page), 40, C_TEXT))
	th.add_child(_sp(0, 0, true))
	var n: Vector2i = _counts(items, _page)
	th.add_child(_lbl(Loc.t("%d / %d açık") % [n.x, n.y], 24, C_DIM))
	c.add_child(th)
	var ln := ColorRect.new()
	ln.color = C_LINE_HI
	ln.custom_minimum_size.y = 3
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ln)
	c.add_child(_sp(0, 8))
	var sel_it: Dictionary = _selected(items, _page)
	var list: Array = _by_cost(items, _page)
	var body: Control
	match variant:
		"a":
			body = _grid_a(list, sel_it)
		"b":
			body = _shelves_b(list, sel_it)
		"c":
			body = _cards_c(list, sel_it)
		_:
			body = _album_d(list, sel_it, n)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list = body as Container
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	_scroll = sc
	c.add_child(sc)
	return c


## ---------------------------------------------------------------- ortak parçalar
func _on_cell(p: Control, it: Dictionary) -> void:
	_clickable(p, _select.bind(it), "row:" + _id(it))
	_anim_list("rows").append(p)
	_anim_nodes["row:" + _id(it)] = p


func _shard_ok(it: Dictionary) -> bool:
	return MetaProgressScript.shards() >= int(it["cost"])


## Kutu altı fiyat: kristal + sayı (yetmiyorsa kırmızı); açıksa yeşil tik (+ SENDE).
func _cell_price(it: Dictionary, owned_text: bool = true, center: bool = true) -> HBoxContainer:
	var h := _h(6)
	if center:
		h.alignment = BoxContainer.ALIGNMENT_CENTER
	if it["open"]:
		h.add_child(Glyph.new(G_CHECK, C_GOOD, 4))
		if owned_text:
			h.add_child(_lbl("SENDE", 32, C_GOOD))
		return h
	var ok: bool = _shard_ok(it)
	h.add_child(DK.ShardIcon.new(24.0, not ok))
	h.add_child(_lbl(str(it["cost"]), 32, C_PRICE if ok else C_BAD))
	return h


## Anahtar da isteyen kilitli öğe: köşe rozeti [anahtar] x3 (yetmiyorsa soluk + kırmızı).
func _key_badge(it: Dictionary) -> Control:
	if not _needs_key(it) or it["open"]:
		return null
	var ok: bool = _key_short(it) == 0
	var h := _h(0)
	h.add_child(KeyIconBox.new(32.0, str(it["key_map"]), not ok))
	h.add_child(_lbl("x%d" % int(it["key_count"]), 16, C_PRICE if ok else C_BAD))
	return h


## Kutunun içerik alanının köşesine iğneler (PanelContainer çocuğu tam alanı kaplar; rozet kendi boyunda köşede kalır).
func _pin(p: Control, n: Control, right: bool, top: bool = true) -> void:
	if n == null:
		return
	var o := Control.new()
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(o)
	o.add_child(n)
	n.anchor_left = 1.0 if right else 0.0
	n.anchor_right = n.anchor_left
	n.anchor_top = 0.0 if top else 1.0
	n.anchor_bottom = n.anchor_top
	n.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	n.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN


func _num(t: String, c: Color) -> Label:
	var l := _lbl(t, 18, c)
	l.add_theme_font_override("font", NUM_FONT)
	return l


func _sil_icon(tex: Texture2D, box: float, tint: Color) -> Control:
	var cc := _icon(tex, box)
	if cc.get_child_count() > 0:
		if _sil_shader == null:
			_sil_shader = Shader.new()
			_sil_shader.code = SIL_CODE
		var m := ShaderMaterial.new()
		m.shader = _sil_shader
		m.set_shader_parameter("tint", tint)
		(cc.get_child(0) as TextureRect).material = m
	return cc


## ---------------------------------------------------------------- A: Yuva Izgarası
const A_COLS := 5
const A_CELL := Vector2(112, 128)


func _grid_a(list: Array, sel_it: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = A_COLS
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for it: Dictionary in list:
		g.add_child(_slot_a(it, _id(it) == _id(sel_it)))
	return g


func _slot_a(it: Dictionary, on: bool) -> Control:
	var st: String = _state(it)
	var fill: Color = HT.PLATE_ON if on else HT.WIN_INSET
	var edge: Color = C_ACCENT if on else (Color(HT.SAVED_EDGE, 0.6) if st == "open" else (HT.RIM if st == "can" else HT.RIM_LO))
	var p := _box(fill, edge, 6, 3, 6)
	p.custom_minimum_size = A_CELL
	var v := _v(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_icon(_small_tex(it), 78, st == "no" and not on))
	v.add_child(_cell_price(it, false))
	p.add_child(v)
	_pin(p, _key_badge(it), false)
	_on_cell(p, it)
	return p


## ---------------------------------------------------------------- B: Fiyat Rafları
const B_STAND := Vector2(80, 72)


func _shelves_b(list: Array, sel_it: Dictionary) -> Control:
	var v := _v(6)
	var groups: Array = [] ## [[fiyat, [öğeler]]]
	for it: Dictionary in list:
		if groups.is_empty() or int(groups[-1][0]) != int(it["cost"]):
			groups.append([int(it["cost"]), []])
		(groups[-1][1] as Array).append(it)
	for g: Array in groups:
		v.add_child(_shelf_head(int(g[0]), g[1]))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 4)
		for it: Dictionary in g[1]:
			row.add_child(_stand_b(it, _id(it) == _id(sel_it)))
		var shelf := _v(0)
		shelf.add_child(_h(0))
		(shelf.get_child(0) as HBoxContainer).add_child(_sp(10))
		(shelf.get_child(0) as HBoxContainer).add_child(row)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shelf.add_child(_plank())
		v.add_child(shelf)
	return v


func _shelf_head(cost: int, items: Array) -> Control:
	var h := _h(8)
	if cost == 0:
		h.add_child(Glyph.new(G_CHECK, C_GOOD, 4))
		h.add_child(_lbl("SENDE", 32, C_GOOD))
	else:
		var ok: bool = MetaProgressScript.shards() >= cost
		h.add_child(DK.ShardIcon.new(24.0, not ok))
		h.add_child(_lbl(str(cost), 32, C_PRICE if ok else C_BAD))
	var ln := ColorRect.new()
	ln.color = Color(HT.RIM_LO, 0.7)
	ln.custom_minimum_size.y = 3
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ln)
	return h


## Raf tahtası: üst ışık + gövde + koyu alt kenar + gölge (paletten, 3 px ızgara).
func _plank() -> Control:
	var v := _v(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for band: Array in [[HT.RIM_HI, 3], [HT.RIM, 6], [HT.OUTLINE, 3], [Color(0, 0, 0, 0.35), 3]]:
		var r := ColorRect.new()
		r.color = band[0]
		r.custom_minimum_size.y = band[1]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
	return v


func _stand_b(it: Dictionary, on: bool) -> Control:
	var st: String = _state(it)
	var p := _box(Color(C_ACCENT, 0.12) if on else Color(0, 0, 0, 0), C_ACCENT if on else Color(0, 0, 0, 0), 3, 3, 6)
	p.custom_minimum_size = B_STAND
	var v := _v(0)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(_icon(_small_tex(it), 64, st == "no" and not on))
	p.add_child(v)
	if st == "open" and int(it["cost"]) > 0:
		_pin(p, Glyph.new(G_CHECK, C_GOOD, 3), true)
	_pin(p, _key_badge(it), false)
	_on_cell(p, it)
	return p


## ---------------------------------------------------------------- C: İki Sütun Kart
const C_CARD := Vector2(295, 66)


func _cards_c(list: Array, sel_it: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	for it: Dictionary in list:
		g.add_child(_card_c(it, _id(it) == _id(sel_it)))
	return g


func _card_c(it: Dictionary, on: bool) -> Control:
	var st: String = _state(it)
	var edge: Color = C_ACCENT if on else (HT.RIM if st == "can" else HT.RIM_LO)
	var p := _box(HT.PLATE_ON if on else HT.WIN_INSET, edge, 6, 3, 6)
	p.custom_minimum_size = C_CARD
	var h := _h(10)
	var well := _box(C_INSET, Color(0, 0, 0, 0), 0, 0, 4)
	well.custom_minimum_size = Vector2(52, 52)
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	well.add_child(_icon(_small_tex(it), 48, st == "no" and not on))
	h.add_child(well)
	var tv := _v(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nl := _lbl(str(it["name"]), 32, C_ACCENT if on else (C_DIM if st == "no" else C_TEXT))
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size.y = 30
	tv.add_child(nl)
	var pr := _h(6)
	if it["open"]:
		pr.add_child(Glyph.new(G_CHECK, C_GOOD, 3))
		pr.add_child(_num(Loc.t("SENDE"), C_GOOD))
	else:
		var ok: bool = _shard_ok(it)
		pr.add_child(DK.ShardIcon.new(23.0, not ok))
		pr.add_child(_num(str(it["cost"]), C_PRICE if ok else C_BAD))
		if _needs_key(it):
			var kok: bool = _key_short(it) == 0
			pr.add_child(_sp(6))
			pr.add_child(KeyIconBox.new(32.0, str(it["key_map"]), not kok))
			pr.add_child(_num("x%d" % int(it["key_count"]), C_PRICE if kok else C_BAD))
	tv.add_child(pr)
	h.add_child(tv)
	p.add_child(h)
	_on_cell(p, it)
	return p


## ---------------------------------------------------------------- D: Koleksiyon Albümü
const D_COLS := 4
const D_CELL := Vector2(144, 126)


func _album_d(list: Array, sel_it: Dictionary, n: Vector2i) -> Control:
	var v := _v(14)
	var bar := Bar.new(float(n.x) / maxf(1.0, float(n.y)), C_GOOD, C_INSET, 15)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(bar)
	var g := GridContainer.new()
	g.columns = D_COLS
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	for it: Dictionary in list:
		g.add_child(_cell_d(it, _id(it) == _id(sel_it)))
	v.add_child(g)
	return v


func _cell_d(it: Dictionary, on: bool) -> Control:
	var st: String = _state(it)
	var p := _box(Color(C_ACCENT, 0.10) if on else Color(0, 0, 0, 0), C_ACCENT if on else Color(0, 0, 0, 0), 6, 3, 6)
	p.custom_minimum_size = D_CELL
	var v := _v(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var hold := Control.new() ## ikon + altındaki koyu oval taban
	hold.custom_minimum_size = Vector2(96, 84)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := OvalBase.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.add_child(base)
	var ic: Control
	if st == "open" or on:
		ic = _icon(_small_tex(it), 78)
	else:
		ic = _sil_icon(_small_tex(it), 78, HT.RIM_HI if st == "can" else HT.RIM_LO)
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_bottom = -6
	hold.add_child(ic)
	v.add_child(hold)
	v.add_child(_cell_price(it, false))
	p.add_child(v)
	_pin(p, _key_badge(it), false)
	_on_cell(p, it)
	return p


## Vitrin tabanı: ikonun ayağında 3 px ızgaralı koyu oval (yumuşak kenar yok).
class OvalBase extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var px: float = 3.0
		var rw: float = floorf(size.x * 0.40 / px) ## yarıçap (piksel adımı)
		var rh: float = 4.0
		var cx: float = floorf(size.x * 0.5 / px) * px
		var cy: float = size.y - rh * px - 3.0
		for j in range(-int(rh) + 1, int(rh)):
			var t: float = float(j) / rh
			var hw: float = floorf(rw * sqrt(maxf(0.0, 1.0 - t * t)))
			draw_rect(Rect2(cx - hw * px, cy + j * px, hw * 2.0 * px, px), Color(HT.RIM_LO, 0.55))
