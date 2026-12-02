extends RefCounted

## PAZAR: SİLAH & MANA KALKANI AYRI BÖLMEDE prototipleri (2026-12-02, oyuna bağlı DEĞİL).
## Kullanıcı: "silahlar ve mana kalkanları dükkan içinde ayrı bir yerde satılsın; oyuncular neyin silah / kalkan / eşya olduğunu karıştırıyor".
## Gerçek level pazarı görünümünü (level_market_view.gd) kurulduktan SONRA yeniden düzenler; satır yüzleri gerçek _fill'den gelir.
##   A Üç Bölme   - listeye 3. başlık "SİLAH & KALKAN" (GELİŞTİRMELER ile EŞYALAR arasında), satırda kılıç / kalkan glifi
##   B Sekmeler   - listenin üstünde SİLAH & KALKAN | EŞYALAR | GELİŞTİRME sekmeleri; açık sekmede SİLAHLAR + MANA KALKANLARI alt başlıkları
##   C Silah Rafı - pazar penceresinin ÜSTÜNDE ayrı ahşap panel: silah + kalkan kartları (büyük simge), liste yalnız eşya + geliştirme
## Teklif dizisi (capture): items = [silah, silah, kalkan, kalkan, eşya x6].

const Market := preload("res://scripts/level_market.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const View := preload("res://scripts/level_market_view.gd")


static func apply(v: String, view: Control) -> void:
	_ensure_slots(view)
	match v:
		"A":
			_apply_a(view)
		"B":
			_apply_b(view)
		"C":
			_apply_c(view)


## Bölümde SECTION_SIZE'dan fazla teklif varsa eksik satır düğmelerini kurar (görünümün _fill / refresh'i dizi boyunca çalışır).
## Bir kare sonra (boylar oturunca): C'de rafı pencerenin hemen üstüne hizalar.
static func post(v: String, view: Control) -> void:
	if v != "C":
		return
	var rim: Control = view.get_node_or_null("ArmsShelf")
	if rim:
		rim.position.y = View.MARKET_RECT.position.y - SHELF_GAP - rim.size.y
		print("VERI raf boyu=", rim.size, " konum=", rim.position)


static func _ensure_slots(view: Control) -> void:
	var box: VBoxContainer = view.get("_item_box")
	var slots: Array = (view.get("_slots") as Dictionary)["items"]
	var n: int = (view.get("offers")["items"] as Array).size()
	for i in range(slots.size(), n):
		var b: Button = view.call("_slot_button", "items", i)
		box.add_child(b)
		slots.append(b)
	view.call("refresh")


static func _type(view: Control, i: int) -> String:
	return str(((view.get("offers")["items"] as Array)[i] as Dictionary).get("type", ""))


static func _arms(view: Control) -> Array:
	var out: Array = []
	var slots: Array = (view.get("_slots") as Dictionary)["items"]
	for i in slots.size():
		if ["weapon", "shield"].has(_type(view, i)):
			out.append(i)
	return out


static func _goods(view: Control) -> Array:
	var out: Array = []
	var slots: Array = (view.get("_slots") as Dictionary)["items"]
	for i in slots.size():
		if not ["weapon", "shield"].has(_type(view, i)):
			out.append(i)
	return out


static func _btn(view: Control, i: int) -> Button:
	return ((view.get("_slots") as Dictionary)["items"] as Array)[i]


## "SİLAH & KALKAN" başlığı: turuncu kılıç + mavi kalkan glifi, yazı başlık altını (diğer bölüm başlıklarıyla aynı dil).
static func _arms_head(k: Object, title: String, pats: Array, cols: Array) -> HBoxContainer:
	var r: HBoxContainer = k.h(12)
	for n in pats.size():
		var g: Control = k.glyph(pats[n], cols[n], 3)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(g)
	r.add_child(k.lbl(title, 32, k.c("accent")))
	return r


## Satırın başlığından önce tür glifi (kılıç turuncu / kalkan mavi) - satırlar _fill ile yeniden kurulunca tekrar çağrılır.
static func _row_glyphs(view: Control, idx: Array) -> void:
	var k: Object = view.get("_k")
	for i: int in idx:
		var face: Node = _btn(view, i).get_node_or_null("Face")
		if face == null:
			continue
		var r: HBoxContainer = face.get_child(0)
		var title: Node = r.get_node("Title")
		var sh: bool = _type(view, i) == "shield"
		var g: Control = k.glyph(DarkKit.G_SHIELD if sh else DarkKit.G_SWORD, Market.TAG_SHIELD if sh else Market.TAG_WEAPON, 3)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(g)
		r.move_child(g, title.get_index())


## ------------------------------------------------------------------ A: Üç Bölme
static func _apply_a(view: Control) -> void:
	var k: Object = view.get("_k")
	var item_box: VBoxContainer = view.get("_item_box")
	var upg_box: VBoxContainer = view.get("_upg_box")
	var lv: VBoxContainer = item_box.get_parent()
	## 3. başlık sığsın diye aralıklar 5 -> 3, bölüm arası 8 -> 4 (satır boyu aynı)
	for c: Container in [lv, item_box, upg_box]:
		c.add_theme_constant_override("separation", 3)
	for c in lv.get_children():
		if not (c is Container) and c is Control:
			(c as Control).custom_minimum_size.y = 4
	var head: HBoxContainer = _arms_head(k, "SİLAH & KALKAN", [DarkKit.G_SWORD, DarkKit.G_SHIELD], [Market.TAG_WEAPON, Market.TAG_SHIELD])
	head.name = "ArmsHead"
	var abox: VBoxContainer = k.v(3)
	abox.name = "ArmsRows"
	var at: int = lv.get_node("ItemsHead").get_index()
	lv.add_child(head)
	lv.move_child(head, at)
	lv.add_child(abox)
	lv.move_child(abox, at + 1)
	var gap: Control = k.sp(0, 4)
	lv.add_child(gap)
	lv.move_child(gap, at + 2)
	## 2 silah + 1 kalkan rafa, 3 eşya listede (toplam satır bugünkü gibi 9)
	var arms: Array = _arms(view)
	var shown: Array = []
	var w: int = 0
	var s: int = 0
	for i: int in arms:
		var sh: bool = _type(view, i) == "shield"
		if (sh and s < 1) or (not sh and w < 2):
			_btn(view, i).reparent(abox, false)
			shown.append(i)
			if sh:
				s += 1
			else:
				w += 1
		else:
			_btn(view, i).visible = false
	var goods: Array = _goods(view)
	for n in goods.size():
		_btn(view, goods[n]).visible = n < 3
	_row_glyphs(view, shown)


## ------------------------------------------------------------------ B: Sekmeler
static func _apply_b(view: Control) -> void:
	var k: Object = view.get("_k")
	var item_box: VBoxContainer = view.get("_item_box")
	var lv: VBoxContainer = item_box.get_parent()
	for c in lv.get_children():
		(c as CanvasItem).visible = false
	var tabs: HBoxContainer = k.h(6)
	tabs.name = "Tabs"
	var specs: Array = [["SİLAH & KALKAN", DarkKit.G_SWORD], ["EŞYALAR", DarkKit.G_BAG], ["GELİŞTİRME", DarkKit.G_HAMMER]]
	for n in specs.size():
		var t: Button = k.rail_tab(str(specs[n][0]), specs[n][1], n == 0, 0.0, 84.0)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(t)
	lv.add_child(tabs)
	lv.move_child(tabs, 0)
	lv.add_child(k.sp(0, 6))
	var wh: HBoxContainer = _arms_head(k, "SİLAHLAR", [DarkKit.G_SWORD], [Market.TAG_WEAPON])
	lv.add_child(wh)
	var wbox: VBoxContainer = k.v(5)
	lv.add_child(wbox)
	lv.add_child(k.sp(0, 12))
	var sh_head: HBoxContainer = _arms_head(k, "MANA KALKANLARI", [DarkKit.G_SHIELD], [Market.TAG_SHIELD])
	lv.add_child(sh_head)
	var sbox: VBoxContainer = k.v(5)
	lv.add_child(sbox)
	for i: int in _arms(view):
		_btn(view, i).reparent(sbox if _type(view, i) == "shield" else wbox, false)


## ------------------------------------------------------------------ C: Silah Rafı (ayrı panel)
const SHELF_GAP := 6.0
const CARD_W := 272.0
const CARD_H := 84.0
const CARD_ICON := 64.0


static func _apply_c(view: Control) -> void:
	var k: Object = view.get("_k")
	var rim: PanelContainer = k.box(HudTheme.RIM, HudTheme.OUTLINE, 8.0, 4, 6)
	rim.name = "ArmsShelf"
	var win: PanelContainer = k.box(k.c("panel"), HudTheme.RIM_LO, 8.0, 3, 4)
	rim.add_child(win)
	var row: HBoxContainer = k.h(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	win.add_child(row)
	## başlık bloğu: glifler üstte, iki satır yazı
	var tb: VBoxContainer = k.v(0)
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	var gl: HBoxContainer = k.h(8)
	gl.add_child(k.glyph(DarkKit.G_SWORD, Market.TAG_WEAPON, 3))
	gl.add_child(k.glyph(DarkKit.G_SHIELD, Market.TAG_SHIELD, 3))
	tb.add_child(gl)
	tb.add_child(k.lbl("SİLAH &", 32, k.c("accent")))
	tb.add_child(k.lbl("KALKAN", 32, k.c("accent")))
	row.add_child(tb)
	var arms: Array = _arms(view)
	var prev_shield: bool = false
	for n in arms.size():
		var i: int = arms[n]
		var sh: bool = _type(view, i) == "shield"
		if sh and not prev_shield:
			var div := ColorRect.new()
			div.color = HudTheme.RIM_LO
			div.custom_minimum_size = Vector2(3, CARD_H - 12.0)
			div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(div)
		prev_shield = sh
		var b: Button = _btn(view, i)
		b.reparent(row, false)
		b.custom_minimum_size = Vector2(CARD_W, CARD_H)
	var mr: Rect2 = View.MARKET_RECT
	view.add_child(rim)
	rim.custom_minimum_size = Vector2(mr.size.x, 0)
	rim.size = Vector2(mr.size.x, 0)
	rim.position = Vector2(mr.position.x, mr.position.y - SHELF_GAP - rim.get_combined_minimum_size().y)
	_card_faces(view)


## Rafın kartları: [kademe şeridi][simge 64][ad / tür glifi + fiyat]; seçili = altın kenar (satırın seçili dili), normalde tür renginde kenar.
static func _card_faces(view: Control) -> void:
	var k: Object = view.get("_k")
	var p: Node = view.get("_player")
	var focus: Array = view.get("_focus")
	for i: int in _arms(view):
		var b: Button = _btn(view, i)
		var old: Node = b.get_node_or_null("Face")
		if old:
			b.remove_child(old)
			old.queue_free()
		var e: Dictionary = (view.get("offers")["items"] as Array)[i]
		var d: Dictionary = Market.describe(e, p)
		var col: Color = d["tag_col"]
		var sel: bool = focus == ["items", i]
		var fill: Color = k.c("panel3") if sel else Color(k.c("panel3"), 0.35)
		var edge: Color = k.c("accent") if sel else Color(col, 0.55)
		var face: PanelContainer = k.box(fill, edge, 8.0, 3, 6)
		face.name = "Face"
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(face)
		b.move_child(face, 0)
		var r: HBoxContainer = k.h(12)
		face.add_child(r)
		var stripe := ColorRect.new()
		stripe.color = Color(col, 0.85)
		stripe.custom_minimum_size = Vector2(6, 0)
		r.add_child(stripe)
		var ic: CenterContainer = k.center(view.call("_icon", d, CARD_ICON, false))
		ic.custom_minimum_size.x = CARD_ICON + 4.0
		r.add_child(ic)
		var tv: VBoxContainer = k.v(0)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(tv)
		## ad: kalkanda " Mana Kalkanı" eki atılır (alt satırda tür yazıyor); alt satır: tür (renkli) + fiyat
		var sh: bool = str(e["type"]) == "shield"
		var name_l: Label = k.lbl(str(d["name"]).replace(" Mana Kalkanı", ""), 32, k.c("text"))
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(name_l)
		var low: HBoxContainer = k.h(8)
		tv.add_child(low)
		low.add_child(k.lbl("KALKAN" if sh else "SİLAH", 32, col.lerp(k.c("text"), 0.2)))
		low.add_child(k.sp(0, 0, true))
		var pr: HBoxContainer = view.call("_price_row", e, 32, false)
		low.add_child(pr)
