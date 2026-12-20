extends "res://scripts/hud_legend_slots.gd"

## Kombo butonu / bağ çizgisi / panel görünüş prototipleri (2026-12-11, oyuna bağlı DEĞİL; kombo_capture.gd DockLegend'in yerine koyar).
## variant: SU_AN | A zincir omurga + yuvarlak madalyon | B altın bağ ipliği + elmas yuva | C sade (çizgi yok, yalnız buton)
## panel_variant: SU_AN | P1 kartlar (silah çipleri + dikey zincirli ikili kartları) | P2 ikili başlıklı kartlar

const LINK_PNG := "C:/Users/perva/Desktop/I need to stay alive/Genel iconlar/Free - Raven Fantasy Icons/Separated Files/16x16/fa705.png"

var variant: String = "SU_AN"
var panel_variant: String = "SU_AN"
var _link_tex: Texture2D = null


func _link() -> Texture2D:
	if _link_tex == null:
		var img: Image = Image.load_from_file(LINK_PNG)
		_link_tex = ImageTexture.create_from_image(img)
	return _link_tex


func _combo_geom() -> Dictionary:
	var g: Dictionary = super()
	if g.is_empty():
		return g
	var b: Rect2 = g["btn"]
	match variant:
		"A":
			g["btn"] = Rect2(Vector2(g["x"] + 18.0, b.position.y - 2.0), Vector2(42, 42))
		"B":
			g["btn"] = Rect2(Vector2(g["x"] + 22.0, b.position.y - 5.0), Vector2(48, 48))
		"C":
			g["btn"] = Rect2(Vector2(g["right"] + 6.0, b.position.y), b.size)
	return g


func _frame(r: Rect2, t: float, col: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, t)), col)
	draw_rect(Rect2(r.position.x, r.end.y - t, r.size.x, t), col)
	draw_rect(Rect2(r.position, Vector2(t, r.size.y)), col)
	draw_rect(Rect2(r.end.x - t, r.position.y, t, r.size.y), col)


func _pring(r: Rect2, col: Color) -> void:
	_frame(r, 4.0, HudTheme.OUTLINE)
	_frame(r.grow(-1.0), 2.0, col)


func _bar(r: Rect2, col: Color) -> void:
	draw_rect(r, HudTheme.OUTLINE)
	draw_rect(r.grow(-1.0), col)


func _chain_v(x: float, y0: float, y1: float, col: Color) -> void:
	var y: float = y0
	var k: int = 0
	while y < y1:
		if k % 2 == 0:
			_pring(Rect2(Vector2(x - 5.0, y), Vector2(10, 14)), col)
		else:
			_bar(Rect2(Vector2(x - 2.0, y - 1.0), Vector2(4, 16)), col)
		y += 11.0
		k += 1


func _chain_h(x0: float, x1: float, y: float, col: Color) -> void:
	var x: float = x0
	var k: int = 0
	while x < x1:
		if k % 2 == 0:
			_pring(Rect2(Vector2(x, y - 5.0), Vector2(14, 10)), col)
		else:
			_bar(Rect2(Vector2(x - 1.0, y - 2.0), Vector2(16, 4)), col)
		x += 11.0
		k += 1


func _dots(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var n: int = maxi(1, int(a.distance_to(b) / 2.0))
	for i in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(n)).round()
		draw_rect(Rect2(p - Vector2(w, w) * 0.5, Vector2(w, w)), col)


func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


func _icon_at(c: Vector2, s: float) -> void:
	draw_texture_rect(_link(), Rect2((c - Vector2(s, s) * 0.5).round(), Vector2(s, s)), false)


func _draw_combo_link() -> void:
	if variant == "SU_AN":
		super()
		return
	var g: Dictionary = _combo_geom()
	if g.is_empty():
		return
	var right: float = g["right"]
	var ys: Array[float] = g["ys"]
	var b: Rect2 = g["btn"]
	var c: Vector2 = b.get_center().round()
	var hot: bool = _combo_open or _combo_hover
	var gold: Color = HudTheme.ACCENT if hot else HudTheme.ACCENT_SOFT
	match variant:
		"A":
			var sx: float = right + 9.0
			for y in ys:
				_chain_h(right - 3.0, sx - 4.0, y + 1.0, gold)
			_chain_v(sx, ys[0] - 5.0, ys[ys.size() - 1] + 2.0, gold)
			_chain_h(sx + 4.0, b.position.x - 2.0, c.y, gold)
			var o: PackedVector2Array = PackedVector2Array()
			var cut: float = 10.0
			for p in [Vector2(cut, 0), Vector2(b.size.x - cut, 0), Vector2(b.size.x, cut), Vector2(b.size.x, b.size.y - cut),
					Vector2(b.size.x - cut, b.size.y), Vector2(cut, b.size.y), Vector2(0, b.size.y - cut), Vector2(0, cut)]:
				o.append(b.position + p)
			draw_colored_polygon(o, HudTheme.OUTLINE)
			var inner: PackedVector2Array = PackedVector2Array()
			for p in o:
				inner.append(p + (c - p).normalized() * 3.0)
			draw_colored_polygon(inner, HudTheme.ACCENT_DK if hot else HudTheme.RIM)
			var core: PackedVector2Array = PackedVector2Array()
			for p in o:
				core.append(p + (c - p).normalized() * 6.0)
			draw_colored_polygon(core, HudTheme.DOCK_INSET)
			_icon_at(c, 32.0)
		"B":
			var glow := Color(HudTheme.ACCENT, 0.22 if hot else 0.12)
			for y in ys:
				var s := Vector2(right + 1.0, y + 1.0)
				var m := Vector2(right + 8.0, y + 1.0)
				_dots(s, m, glow, 7.0)
				_dots(m, c, glow, 7.0)
			for y in ys:
				var s2 := Vector2(right + 1.0, y + 1.0)
				var m2 := Vector2(right + 8.0, y + 1.0)
				_dots(s2, m2, HudTheme.OUTLINE, 5.0)
				_dots(m2, c, HudTheme.OUTLINE, 5.0)
			for y in ys:
				var s3 := Vector2(right + 1.0, y + 1.0)
				var m3 := Vector2(right + 8.0, y + 1.0)
				_dots(s3, m3, gold, 3.0)
				_dots(m3, c, gold, 3.0)
				_diamond(s3, 6.0, HudTheme.OUTLINE)
				_diamond(s3, 4.0, gold)
			_diamond(c, b.size.x * 0.5 + 2.0, HudTheme.OUTLINE)
			_diamond(c, b.size.x * 0.5 - 1.0, gold)
			_diamond(c, b.size.x * 0.5 - 4.0, HudTheme.DOCK_INSET)
			_icon_at(c, 32.0)
		"C":
			draw_rect(Rect2(b.position + Vector2(0, 3), b.size - Vector2(0, 6)), HudTheme.OUTLINE)
			draw_rect(Rect2(b.position + Vector2(3, 0), b.size - Vector2(6, 0)), HudTheme.OUTLINE)
			draw_rect(b.grow(-3.0), HudTheme.RIM_HI if _combo_hover else HudTheme.RIM)
			if _combo_open:
				_frame(b.grow(-3.0), 2.0, HudTheme.ACCENT)
			_icon_at(c, 32.0)


func _card(fill: Color, edge: Color, pad: float) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(3)
	st.set_corner_radius_all(0)
	st.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _tex(t: Texture2D, s: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = Vector2(s, s)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


func _num(v: float, col: Color) -> Label:
	var l: Label = _clbl(DamageStatsScript.fmt(v), NUM_FONT, CP_NUM_FS, col)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _combo_text(n: int, desc: String, dealt: Dictionary, util: Dictionary) -> String:
	var s: String = _bb_safe(desc)
	var dmg: float = ComboInfo.combo_damage(n, util)
	if dmg > 0.0:
		s += "\n" + _gain_line(GAIN_DMG, dmg, HudTheme.GOOD)
	return s


func _rebuild_combo_panel() -> void:
	if panel_variant == "SU_AN":
		super()
		return
	for ch in _combo_panel.get_children():
		_combo_panel.remove_child(ch)
		ch.queue_free()
	_combo_nums.clear()
	var dealt: Dictionary = BalanceLogScript.dealt_snapshot()
	var util: Dictionary = BalanceLogScript.util_snapshot()
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 4)
	_combo_panel.add_child(m)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(CP_W, 0)
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_tex(_link(), 32.0))
	head.add_child(_clbl(tr(COMBO_TITLE), KEY_FONT, CP_FS, HudTheme.ACCENT))
	v.add_child(head)
	var icon_of: Dictionary = {}
	for i in _w_entries.size():
		icon_of[str((_w_entries[i] as Dictionary).get("key", ""))] = _w_icons[i] if i < _w_icons.size() else null
	var keys: Array = ComboInfo.combo_keys(_w_entries)
	var pairs: Array = []
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			pairs.append([str(keys[i]), str(keys[j])])
	if panel_variant == "P1":
		var cap := _crich(CP_W)
		cap.text = _bb_dim("Kendi başına verdikleri hasar")
		v.add_child(cap)
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 8)
		chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in keys:
			var chip := _card(HudTheme.DOCK_INSET, HudTheme.RIM_LO, 6.0)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(_tex(icon_of.get(k), 32.0))
			h.add_child(_num(ComboInfo.own_damage(str(k), dealt, util), HudTheme.PRICE))
			chip.add_child(h)
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chips.add_child(chip)
		v.add_child(chips)
		for p in pairs:
			var info: Dictionary = ComboInfo.pair_info(p[0], p[1])
			var live: bool = not info.is_empty() and bool(info.get("live", false))
			var card := _card(Color(HudTheme.DOCK_INSET, 0.92), HudTheme.ACCENT_DK if live else HudTheme.RIM_LO, 10.0)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 0)
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			col.add_child(_tex(icon_of.get(p[0]), 32.0))
			var lk := _tex(_link(), 16.0)
			lk.modulate = Color.WHITE if live else Color(1, 1, 1, 0.35)
			col.add_child(lk)
			col.add_child(_tex(icon_of.get(p[1]), 32.0))
			row.add_child(col)
			var rt := _crich(CP_W - 32.0 - 12.0 - 26.0)
			rt.text = _combo_text(int(info["n"]), Loc.pct(tr(str(info.get("desc", "")))), dealt, util) if live else _bb_dim(tr(NO_COMBO))
			row.add_child(rt)
			card.add_child(row)
			v.add_child(card)
	else:
		for p in pairs:
			var info2: Dictionary = ComboInfo.pair_info(p[0], p[1])
			var live2: bool = not info2.is_empty() and bool(info2.get("live", false))
			var card2 := _card(Color(HudTheme.DOCK_INSET, 0.92), HudTheme.ACCENT_DK if live2 else HudTheme.RIM_LO, 10.0)
			var vv := VBoxContainer.new()
			vv.add_theme_constant_override("separation", 4)
			vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var hh := HBoxContainer.new()
			hh.add_theme_constant_override("separation", 6)
			hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for idx in 2:
				var k2: String = str(p[idx])
				hh.add_child(_tex(icon_of.get(k2), 32.0))
				hh.add_child(_clbl(WeaponCatalogScript.display_name(k2), KEY_FONT, CP_FS, HudTheme.TEXT if live2 else HudTheme.DIM))
				hh.add_child(_num(ComboInfo.own_damage(k2, dealt, util), HudTheme.PRICE))
				if idx == 0:
					var lk2 := _tex(_link(), 32.0)
					lk2.modulate = Color.WHITE if live2 else Color(1, 1, 1, 0.35)
					hh.add_child(lk2)
			vv.add_child(hh)
			var rt2 := _crich(CP_W - 26.0)
			rt2.text = _combo_text(int(info2["n"]), Loc.pct(tr(str(info2.get("desc", "")))), dealt, util) if live2 else _bb_dim(tr(NO_COMBO))
			vv.add_child(rt2)
			card2.add_child(vv)
			v.add_child(card2)
	_combo_panel.reset_size()
