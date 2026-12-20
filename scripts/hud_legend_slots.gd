extends Control
const Loc := preload("res://scripts/localization.gd")


const PixelIcons := preload("res://scripts/hud_pixel_icons.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const NUM_FONT: FontFile = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const PANEL_SIZE := Vector2(116, 140)
const ComboInfo := preload("res://scripts/weapon_combo_info.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")
const COMBO_ICON: Texture2D = preload("res://assets/ui/hud_silah_kombo.png")
const WEAPON_EAR_OUT := 127.0
const BRK_GAP := 4.0
const BTN := 48.0
const BTN_DX := 22.0
const COMBO_GAP := 14.0
const COMBO_OPEN_SEC := 0.18
const COMBO_CLOSE_SEC := 0.12
const COMBO_POP_SCALE := 0.86
const COMBO_STEM_MIN := 30.0
const CP_MIN_W := 320.0
const COMBO_TITLE := "Silah Kombinasyonları"
const OWN_DMG := "Kendi hasarı: %s"
const OWN_CAPTION := "Kendi başına verdikleri hasar"
const GAIN_DMG := "Bu oyunda %s hasar verdi"
const GAIN_HEAL := "Bu oyunda %s can yeniledi"
const GAIN_SHIELD := "Bu oyunda %s kalkan verdi"
const NO_COMBO := "Bu ikilinin kombosu henüz yok"
const NEED_PAIR := "İkinci silahı alınca kombolar burada görünür"
const TRIGGERED := "Bu oyunda %s kez tetiklendi"
const ALWAYS_ON := "Her zaman etkin"
const CP_W := 560.0
const CP_FS := 32
const CP_NUM_FS := 18
const CP_ICON := 32.0
const CP_SEP := 10.0
const CP_LINK := 16.0
const CP_CHIP_GAP := 8
const W_EAR_W := 57.0
const W_EAR_TUCK := 12.0
const W_EAR_H := 40.0
const W_EAR_STEP := 43.0
const W_INSET := 34.0
const W_PER_COL := 3
const W_AREA_MAX := 6
const W_EMPTY_TIP := "Silah Yuvası (Boş)"
const SLOT := 40.0
const CELLS: Array[Vector2] = [Vector2(22, 8), Vector2(66, 8), Vector2(22, 50), Vector2(66, 50), Vector2(22, 92), Vector2(66, 92)]
const CROWN_PX := 80.0
const CROWN_T := 2.0
const CROWN_ICON_K := 2.0
const CROWN_SINK := 2.0
const VIS_LEFT := 18.0
const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")
var tray_frame: bool = false
const SLOT_UNDER := HudTheme.DOCK_INSET
const EMPTY_RING := HudTheme.RIM_LO
const EMPTY_MARK := HudTheme.DOCK_MARK
const EMPTY_TIP := "Efsanevi Eşya Yuvası (Boş)"
const SHIELD_UNDER := Color(0.06, 0.1, 0.17)
const SHIELD_RING := Color(0.36, 0.66, 0.95)
const SHIELD_RING_EMPTY := Color(0.2, 0.28, 0.38)
const SHIELD_MARK := Color(0.14, 0.2, 0.29)
const SHIELD_EMPTY_TIP := "Mana Kalkanı Yuvası (Boş)"
const ICON_PX := 32
const REFRESH_INTERVAL := 0.25

const ManaShieldFx := preload("res://scripts/mana_shield_fx.gd")
const KEY_FONT: FontFile = preload("res://assets/fonts/m5x7.ttf")
const KEY_FS := 32
const KEY_TEXT_OFF := Color(1, 1, 0.7, 1)
const FX_PERIOD := 2.1
const FX_OPEN := 0.45
const FX_FADE_OFF := 0.25
static var _fx_cache: Dictionary = {}
var _fx: Control = null
var _player: Node = null
var _shield_on: bool = false
var _on_since: float = -10.0
var _off_since: float = -10.0
var _key_label: String = ""
var _ramp: Array = []
var _sil_tex: Texture2D = null
var _halo_tex: Texture2D = null
var _path: Array = []
var _path_box: Rect2 = Rect2()

var _keys: Array[String] = []
var _icons: Array[Texture2D] = []
var _areas: Array[Control] = []
var _shield_area: Control = null
var _w_areas: Array[Control] = []
var _w_sig: String = "?"
var _w_entries: Array = []
var _w_icons: Array[Texture2D] = []
var _w_max: int = 3
var _combo_btn: Control = null
var _combo_open: bool = false
var _combo_hover: bool = false
var _combo_panel: PanelContainer = null
var _combo_sig: String = "?"
var _combo_nums: Array = []
var _combo_anim: float = 0.0
var _cp_w: float = CP_W
var _combo_tw: Tween = null
var _shield_key: String = ""
var _shield_sig: String = "?"
var _shield_tex: Texture2D = null
var _timer: float = 0.0
var _panel_box: StyleBox = null
var _ring: Color = Color.WHITE
static var _shield_icon_cache: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel_box = UIKit.panel_style("dock_side_legend")
	_ring = (TierSystem.COLORS[Items.KADEME_EFSANEVI - 1] as Color).lightened(0.25)
	for i in CELLS.size():
		_areas.append(_make_area("Slot%d" % i, CELLS[i], EMPTY_TIP))
	_shield_area = _make_area("ShieldSlot", Vector2.ZERO, SHIELD_EMPTY_TIP)
	for i in W_AREA_MAX:
		_w_areas.append(_make_area("WeaponSlot%d" % i, Vector2.ZERO, W_EMPTY_TIP))
	_combo_btn = _make_area("ComboButton", Vector2.ZERO, COMBO_TITLE)
	_combo_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_combo_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_combo_btn.gui_input.connect(_on_combo_input)
	_combo_btn.mouse_entered.connect(_set_combo_hover.bind(true))
	_combo_btn.mouse_exited.connect(_set_combo_hover.bind(false))
	_combo_panel = PanelContainer.new()
	_combo_panel.name = "ComboPanel"
	_combo_panel.top_level = true
	_combo_panel.visible = false
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override("panel", UIKit.panel_style("dock_side_legend"))
	add_child(_combo_panel)
	set_notify_transform(true)
	_fx = Control.new()
	_fx.name = "ShieldFx"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = mat
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_refresh()


func _make_area(node_name: String, pos: Vector2, tip: String) -> Control:
	var a := Control.new()
	a.name = node_name
	a.position = pos
	a.size = Vector2(SLOT, SLOT)
	a.mouse_filter = Control.MOUSE_FILTER_PASS
	a.tooltip_text = tip
	add_child(a)
	return a


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_RESIZED:
		_place_shield_area()
		_place_weapon_areas()
		queue_redraw()
		if _fx:
			_fx.queue_redraw()


func _place_shield_area() -> void:
	if _shield_area == null or not is_inside_tree():
		return
	var slot: Rect2 = _crown_px()["slot"]
	var inv: Transform2D = get_global_transform().affine_inverse()
	var a: Vector2 = inv * slot.position
	_shield_area.position = a
	_shield_area.size = inv * slot.end - a


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_INTERVAL
		_refresh()
	var on: bool = not _ramp.is_empty() and _player != null and is_instance_valid(_player) and bool(_player.get("mana_shield_on"))
	if on != _shield_on:
		_shield_on = on
		if on:
			_on_since = _now()
		else:
			_off_since = _now()
		queue_redraw()
	if _fx and (_shield_on or _now() - _off_since < FX_FADE_OFF + 0.05):
		_fx.queue_redraw()


static func _now() -> float:
	return Time.get_ticks_msec() * 0.001


func _refresh() -> void:
	var keys: Array[String] = []
	for it in GameManager.owned_items:
		var key: String = str((it as Dictionary).get("key", ""))
		if Items.kademe(key) == Items.KADEME_EFSANEVI and keys.size() < CELLS.size():
			keys.append(key)
	var dirty: bool = false
	if keys != _keys:
		_keys = keys
		_icons.clear()
		for k in keys:
			_icons.append(Items.icon(k))
		for i in _areas.size():
			_areas[i].tooltip_text = ("%s\n%s" % [tr(Items.item_name(_keys[i])), Items.describe(_keys[i])]) if i < _keys.size() else EMPTY_TIP
		dirty = true
	var shield_key: String = ShieldEnchantDefs.owned_type()
	var shield_sig: String = shield_key + ":" + str(GameManager.shield_enchant_ups)
	if shield_sig != _shield_sig:
		_shield_sig = shield_sig
		_shield_key = shield_key
		_shield_tex = _shield_icon(shield_key)
		_shield_area.tooltip_text = _shield_tip()
		_ramp = theme_ramp(shield_key)
		_build_icon_fx()
		dirty = true
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	var kl: String = GameManager.get_action_hint_label("mana_shield").to_upper() if ShieldEnchantDefs.can_toggle() else ""
	if kl != _key_label:
		_key_label = kl
		dirty = true
	if _refresh_weapons():
		dirty = true
	if dirty:
		queue_redraw()
	_place_shield_area()
	_place_weapon_areas()
	_refresh_damage()


func _refresh_weapons() -> bool:
	var mx: int = W_PER_COL
	if _player != null and is_instance_valid(_player) and _player.has_method("get_weapon_display_slots"):
		mx = int(_player.call("get_weapon_display_slots"))
	mx = clampi(mx, 0, W_AREA_MAX)
	var parts: PackedStringArray = [str(mx)]
	for w in GameManager.owned_weapons:
		parts.append("%s:%d" % [str((w as Dictionary).get("key", "")), int((w as Dictionary).get("level", 1))])
	var sig: String = "|".join(parts)
	if sig == _w_sig:
		return false
	_w_sig = sig
	_w_max = mx
	_w_entries.clear()
	_w_icons.clear()
	for w in GameManager.owned_weapons:
		if _w_entries.size() >= _w_max:
			break
		var key: String = str((w as Dictionary).get("key", ""))
		_w_entries.append(w)
		var path: String = str(WeaponCatalogScript.ICONS.get(key, ""))
		_w_icons.append(load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null)
	for i in _w_areas.size():
		_w_areas[i].visible = i < _w_max
		if i < _w_entries.size():
			var e: Dictionary = _w_entries[i]
			var key: String = str(e.get("key", ""))
			_w_areas[i].tooltip_text = _weapon_tip(key, int(e.get("level", 1)), 0.0)
		else:
			_w_areas[i].tooltip_text = tr(W_EMPTY_TIP)
	return true


func _weapon_tip(key: String, level: int, own: float) -> String:
	return "%s\n%s\n%s\n%s" % [WeaponCatalogScript.display_name(key), tr(OWN_DMG) % DamageStatsScript.fmt(own),
		Loc.t("Seviye %d") % level, WeaponCatalogScript.trait_text(key)]


func _refresh_damage() -> void:
	if _w_entries.is_empty():
		return
	var dealt: Dictionary = BalanceLogScript.dealt_snapshot()
	var util: Dictionary = BalanceLogScript.util_snapshot()
	for i in _w_entries.size():
		var e: Dictionary = _w_entries[i]
		var key: String = str(e.get("key", ""))
		_w_areas[i].tooltip_text = _weapon_tip(key, int(e.get("level", 1)), ComboInfo.own_damage(key, dealt, util))
	if _combo_open:
		_update_combo_panel(dealt, util)


func _combo_geom() -> Dictionary:
	var rects: Array[Rect2] = _w_ear_rects()
	if rects.is_empty():
		return {}
	var right: float = 0.0
	for r in rects:
		right = maxf(right, r.end.x)
	var ys: Array[float] = []
	for i in mini(rects.size(), W_PER_COL):
		ys.append(roundf(rects[i].get_center().y) - 1.0)
	var x: float = right + BRK_GAP
	var mid: float = roundf((ys[0] + ys[ys.size() - 1]) * 0.5)
	var btn := Rect2(Vector2(x + BTN_DX, mid - BTN * 0.5), Vector2(BTN, BTN))
	return {"right": right, "x": x, "ys": ys, "btn": btn}


func _set_combo_hover(on: bool) -> void:
	_combo_hover = on
	queue_redraw()


func _on_combo_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_combo_btn.accept_event()
		set_combo_open(not _combo_open)


func set_combo_open(on: bool) -> void:
	if on == _combo_open:
		return
	_combo_open = on
	if _combo_tw and _combo_tw.is_valid():
		_combo_tw.kill()
	if on:
		_combo_sig = "?"
		_combo_panel.visible = true
		_update_combo_panel(BalanceLogScript.dealt_snapshot(), BalanceLogScript.util_snapshot())
	if not is_inside_tree():
		_set_combo_anim(1.0 if on else 0.0)
		_combo_panel.visible = on
		return
	_combo_tw = create_tween()
	if on:
		_combo_tw.tween_method(_set_combo_anim, _combo_anim, 1.0, COMBO_OPEN_SEC * (1.0 - _combo_anim)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_combo_tw.tween_method(_set_combo_anim, _combo_anim, 0.0, COMBO_CLOSE_SEC * _combo_anim).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_combo_tw.tween_callback(_combo_panel.hide)
	queue_redraw()


func _set_combo_anim(t: float) -> void:
	_combo_anim = t
	var k: float = lerpf(COMBO_POP_SCALE, 1.0, t)
	_combo_panel.scale = Vector2(k, k)
	_combo_panel.modulate.a = t
	queue_redraw()


func is_combo_open() -> bool:
	return _combo_open


func _clbl(text: String, font: Font, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	return l


func _cicon(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(CP_ICON, CP_ICON)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _cdivider() -> ColorRect:
	var d := ColorRect.new()
	d.color = HudTheme.DIVIDER
	d.custom_minimum_size = Vector2(0, 2)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func _crich(width: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(width, 0)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", KEY_FONT)
	r.add_theme_font_size_override("normal_font_size", CP_FS)
	r.add_theme_color_override("default_color", HudTheme.TEXT)
	return r


static func _bb_safe(s: String) -> String:
	return s.replace("[", "[lb]")


static func _bb_num(s: String, col: Color) -> String:
	return "[color=#%s][font=%s][font_size=%d]%s[/font_size][/font][/color]" % [col.to_html(false), NUM_FONT.resource_path, CP_NUM_FS, s]


static func _bb_dim(s: String) -> String:
	return "[color=#%s]%s[/color]" % [HudTheme.DIM.to_html(false), _bb_safe(s)]


func _gain_line(tmpl: String, v: float, col: Color) -> String:
	var parts: PackedStringArray = tr(tmpl).split("%s")
	if parts.size() != 2:
		return ""
	return "[color=#%s]%s[/color]%s[color=#%s]%s[/color]" % [HudTheme.DIM.to_html(false), _bb_safe(parts[0]), _bb_num(DamageStatsScript.fmt(v), col),
		HudTheme.DIM.to_html(false), _bb_safe(parts[1])]


func _ccard(fill: Color, edge: Color, pad: float) -> PanelContainer:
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


func _rebuild_combo_panel() -> void:
	for c in _combo_panel.get_children():
		_combo_panel.remove_child(c)
		c.queue_free()
	_combo_nums.clear()
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 4)
	_combo_panel.add_child(m)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(_cp_w, 0)
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(CP_SEP))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_cicon(COMBO_ICON))
	var title: Label = _clbl(tr(COMBO_TITLE), KEY_FONT, CP_FS, HudTheme.ACCENT)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	v.add_child(head)
	var cap := _crich(_cp_w)
	cap.text = _bb_dim(tr(OWN_CAPTION))
	v.add_child(cap)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", CP_CHIP_GAP)
	chips.add_theme_constant_override("v_separation", CP_CHIP_GAP)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_w: float = floorf((_cp_w - 2.0 * CP_CHIP_GAP) / 3.0)
	var icon_of: Dictionary = {}
	for i in _w_entries.size():
		var key: String = str((_w_entries[i] as Dictionary).get("key", ""))
		var tex: Texture2D = _w_icons[i] if i < _w_icons.size() else null
		if not icon_of.has(key):
			icon_of[key] = tex
		var chip := _ccard(HudTheme.DOCK_INSET, HudTheme.RIM_LO, 6.0)
		chip.custom_minimum_size = Vector2(chip_w, 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := _cicon(tex)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var num: Label = _clbl("", NUM_FONT, CP_NUM_FS, HudTheme.PRICE)
		num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		num.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.add_child(num)
		chip.add_child(h)
		chips.add_child(chip)
		_combo_nums.append([num, "own", key, "", ""])
	v.add_child(chips)
	var keys: Array = ComboInfo.combo_keys(_w_entries)
	if keys.size() < 2:
		var hint := _crich(_cp_w)
		hint.text = _bb_dim(tr(NEED_PAIR))
		v.add_child(hint)
	var idle: Array = []
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: String = str(keys[i])
			var b: String = str(keys[j])
			var info: Dictionary = ComboInfo.pair_info(a, b)
			if info.is_empty() or not bool(info.get("live", false)):
				idle.append([a, b])
				continue
			var rt := _combo_card(v, icon_of.get(a), icon_of.get(b), true)
			_combo_nums.append([rt, "combo", int(info["n"]), _bb_safe(Loc.pct(tr(str(info.get("desc", ""))))), str(info.get("type", ""))])
	for p in idle:
		var rt2 := _combo_card(v, icon_of.get(p[0]), icon_of.get(p[1]), false)
		rt2.text = _bb_dim(tr(NO_COMBO))
	_combo_panel.reset_size()


func _combo_card(v: VBoxContainer, ta: Variant, tb: Variant, live: bool) -> RichTextLabel:
	var card := _ccard(Color(HudTheme.DOCK_INSET, 0.92), HudTheme.ACCENT_DK if live else HudTheme.RIM_LO, 10.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(_cicon(ta as Texture2D))
	var lk := _cicon(COMBO_ICON)
	lk.custom_minimum_size = Vector2(CP_ICON, CP_LINK)
	if not live:
		lk.modulate = Color(1, 1, 1, 0.35)
	col.add_child(lk)
	col.add_child(_cicon(tb as Texture2D))
	row.add_child(col)
	var rt := _crich(_cp_w - CP_ICON - 12.0 - 26.0)
	row.add_child(rt)
	card.add_child(row)
	v.add_child(card)
	return rt


func _update_combo_panel(dealt: Dictionary, util: Dictionary) -> void:
	var fit_w: float = _combo_fit_w()
	var sig: String = "%s|%d" % [_w_sig, int(fit_w)]
	if _combo_sig != sig:
		_combo_sig = sig
		_cp_w = fit_w
		_rebuild_combo_panel()
	var gain: Dictionary = BalanceLogScript.gain_snapshot()
	var changed: bool = false
	for n in _combo_nums:
		if str(n[1]) == "own":
			var lb: Label = n[0]
			var t: String = DamageStatsScript.fmt(ComboInfo.own_damage(str(n[2]), dealt, util))
			if lb.text != t:
				lb.text = t
				changed = true
			continue
		var rt: RichTextLabel = n[0]
		var s: String = str(n[3])
		var lines: PackedStringArray = []
		var dmg: float = ComboInfo.combo_damage(int(n[2]), util)
		var g: Array = ComboInfo.combo_gain(int(n[2]), gain)
		if dmg > 0.0:
			lines.append(_gain_line(GAIN_DMG, dmg, HudTheme.GOOD))
		if float(g[0]) > 0.0:
			lines.append(_gain_line(GAIN_HEAL, float(g[0]), HudTheme.HP_GREEN))
		if float(g[1]) > 0.0:
			lines.append(_gain_line(GAIN_SHIELD, float(g[1]), HudTheme.SHIELD_BAR))
		if lines.is_empty():
			var hits: float = ComboInfo.combo_triggers(int(n[2]), util)
			if hits > 0.0:
				lines.append(_gain_line(TRIGGERED, hits, HudTheme.ACCENT))
			elif str(n[4]) == "kalici":
				lines.append(_bb_dim(tr(ALWAYS_ON)))
		if not lines.is_empty():
			s += "\n" + "\n".join(lines)
		if rt.text != s:
			rt.text = s
			changed = true
	_place_combo_panel()
	if changed:
		_place_combo_panel.call_deferred()


func _place_combo_panel() -> void:
	if _combo_panel == null or not _combo_open:
		return
	var g: Dictionary = _combo_geom()
	if g.is_empty():
		return
	var c: Vector2 = (g["btn"] as Rect2).get_center().round()
	var sz: Vector2 = _combo_panel.get_combined_minimum_size()
	_combo_panel.size = sz
	var pad: Array = _combo_frame_pad()
	var bottom: float = roundf((get_global_transform() * Vector2(0.0, size.y)).y)
	var y: float = minf(bottom - sz.y, c.y - COMBO_STEM_MIN)
	var np := Vector2(_combo_left() + pad[0], roundf(maxf(y, 8.0 + pad[1])))
	if np != _combo_panel.position:
		_combo_panel.position = np
		queue_redraw()
	_combo_panel.pivot_offset = Vector2(-pad[0], c.y - np.y)


func _combo_tip_r() -> float:
	return BTN * 0.5 + 2.0


func _combo_left() -> float:
	var g: Dictionary = _combo_geom()
	if g.is_empty():
		return 0.0
	return roundf((g["btn"] as Rect2).get_center().x + _combo_tip_r() + COMBO_GAP)


func _combo_fit_w() -> float:
	if _combo_panel == null or _combo_geom().is_empty():
		return CP_W
	var pad: Array = _combo_frame_pad()
	var sb: StyleBox = _combo_panel.get_theme_stylebox("panel")
	var chrome: float = pad[0] + pad[2] + sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT) + 8.0
	var avail: float = get_viewport_rect().size.x - 8.0 - _combo_left() - chrome
	return clampf(floorf(avail), CP_MIN_W, CP_W)


func _combo_frame_pad() -> Array:
	var sb: StyleBox = _combo_panel.get_theme_stylebox("panel")
	var inner: Variant = sb.get("inner")
	if inner is StyleBox:
		sb = inner
	if sb is StyleBoxTexture or sb is StyleBoxFlat:
		return [float(sb.get("expand_margin_left")), float(sb.get("expand_margin_top")), float(sb.get("expand_margin_right")), float(sb.get("expand_margin_bottom"))]
	return [0.0, 0.0, 0.0, 0.0]


func _w_ear_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var xf: Transform2D = get_global_transform()
	var right: float = roundf((xf * Vector2(size.x, 0.0)).x)
	var top: float = (xf * Vector2.ZERO).y
	var bottom: float = (xf * Vector2(0.0, size.y)).y
	var col_h: float = W_EAR_STEP * float(W_PER_COL - 1) + W_EAR_H
	var y0: float = roundf(top + (bottom - top - col_h) * 0.5)
	for i in _w_max:
		var col: int = int(float(i) / float(W_PER_COL))
		var row: int = i % W_PER_COL
		out.append(Rect2(Vector2(right - W_EAR_TUCK + col * (W_EAR_W - W_EAR_TUCK), y0 + row * W_EAR_STEP), Vector2(W_EAR_W, W_EAR_H)))
	return out


func _w_inset(r: Rect2) -> Rect2:
	return Rect2(r.position + Vector2(W_EAR_TUCK + 4.0, 3.0), Vector2(W_INSET, W_INSET))


func _place_weapon_areas() -> void:
	if _w_areas.is_empty() or not is_inside_tree():
		return
	var rects: Array[Rect2] = _w_ear_rects()
	var inv: Transform2D = get_global_transform().affine_inverse()
	for i in rects.size():
		var ins: Rect2 = _w_inset(rects[i])
		var a: Vector2 = inv * ins.position
		_w_areas[i].position = a
		_w_areas[i].size = inv * ins.end - a
	var g: Dictionary = _combo_geom()
	_combo_btn.visible = not g.is_empty()
	if not g.is_empty():
		var br: Rect2 = g["btn"]
		var b0: Vector2 = inv * br.position
		_combo_btn.position = b0
		_combo_btn.size = inv * br.end - b0
	_place_combo_panel()


func _draw_weapon_ears() -> void:
	var rects: Array[Rect2] = _w_ear_rects()
	if rects.is_empty():
		return
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	for i in range(rects.size() - 1, -1, -1):
		var r: Rect2 = rects[i]
		draw_rect(Rect2(r.position + Vector2(0, 3), r.size - Vector2(0, 6)), HudTheme.OUTLINE)
		draw_rect(Rect2(r.position + Vector2(0, 0), r.size - Vector2(3, 0)), HudTheme.OUTLINE)
		draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), HudTheme.RIM)
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6.0, 2.0)), HudTheme.RIM_HI)
		draw_rect(Rect2(r.position.x + 3.0, r.end.y - 5.0, r.size.x - 6.0, 2.0), HudTheme.RIM_LO)
		var ins: Rect2 = _w_inset(r)
		draw_rect(ins, HudTheme.OUTLINE)
		ins = ins.grow(-1.0)
		draw_rect(ins, SLOT_UNDER)
		var tex: Texture2D = _w_icons[i] if i < _w_icons.size() else null
		if tex:
			draw_texture_rect(tex, Rect2(ins.position, Vector2(32, 32)), false)
			var t: String = str(int((_w_entries[i] as Dictionary).get("level", 1)))
			var tw: float = NUM_FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var tp := Vector2(roundf(ins.end.x - tw - 1.0), ins.end.y - 1.0)
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
				draw_string(NUM_FONT, tp + d, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, HudTheme.OUTLINE)
			draw_string(NUM_FONT, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, HudTheme.ACCENT)
		else:
			PixelIcons.draw_flat(self, PixelIcons.SWORD, ins.position + Vector2(4, 4), 3.0, EMPTY_MARK)
	_draw_combo_link()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _dots(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var n: int = maxi(1, int(a.distance_to(b) / 2.0))
	for i in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(n)).round()
		draw_rect(Rect2(p - Vector2(w, w) * 0.5, Vector2(w, w)), col)


func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


func _draw_combo_link() -> void:
	var g: Dictionary = _combo_geom()
	if g.is_empty():
		return
	var right: float = g["right"]
	var ys: Array[float] = []
	for i in (g["ys"] as Array).size():
		if i < _w_entries.size():
			ys.append(g["ys"][i])
	var b: Rect2 = g["btn"]
	var c: Vector2 = b.get_center().round()
	var hot: bool = _combo_open or _combo_hover
	var gold: Color = HudTheme.ACCENT if hot else HudTheme.ACCENT_SOFT
	var passes: Array = [[Color(HudTheme.ACCENT, 0.22 if hot else 0.12), 7.0], [HudTheme.OUTLINE, 5.0], [gold, 3.0]]
	for ps: Array in passes:
		for y in ys:
			var s := Vector2(right + 1.0, y + 1.0)
			var m := Vector2(right + 8.0, y + 1.0)
			_dots(s, m, ps[0], ps[1])
			_dots(m, c, ps[0], ps[1])
	for y in ys:
		var s2 := Vector2(right + 1.0, y + 1.0)
		_diamond(s2, 6.0, HudTheme.OUTLINE)
		_diamond(s2, 4.0, gold)
	_draw_combo_stem(c)
	_diamond(c, b.size.x * 0.5 + 2.0, HudTheme.OUTLINE)
	_diamond(c, b.size.x * 0.5 - 1.0, gold)
	_diamond(c, b.size.x * 0.5 - 4.0, HudTheme.DOCK_INSET)
	draw_texture_rect(COMBO_ICON, Rect2((c - Vector2(16, 16)).round(), Vector2(32, 32)), false)


func _draw_combo_stem(c: Vector2) -> void:
	if _combo_anim <= 0.0 or _combo_panel == null or not _combo_panel.visible:
		return
	var edge: float = _combo_panel.position.x - _combo_frame_pad()[0] + 3.0
	var s := Vector2(c.x + _combo_tip_r() - 2.0, c.y)
	var e := Vector2(roundf(lerpf(s.x, edge, _combo_anim)), c.y)
	var a: float = _combo_anim
	for ps: Array in [[Color(HudTheme.ACCENT, 0.22 * a), 7.0], [Color(HudTheme.OUTLINE, a), 5.0], [Color(HudTheme.ACCENT, a), 3.0]]:
		_dots(s, e, ps[0], ps[1])


func _shield_tip() -> String:
	if _shield_key == ShieldEnchantDefs.STANDART:
		return SHIELD_EMPTY_TIP
	var st: Dictionary = ShieldEnchantDefs.stats()
	if st.is_empty():
		return SHIELD_EMPTY_TIP
	var lines: Array[String] = [tr(str(st["name"]))]
	var desc: String = str((ShieldEnchantDefs.TYPES[_shield_key] as Dictionary).get("desc", ""))
	if desc != "":
		lines.append(Loc.pct(tr(desc)))
	lines.append("")
	lines.append(tr("Mana Kalkanı: %d") % int(round(float(st["power"]))))
	lines.append(tr("Hasar soğurma: %%%d") % int(round(float(st["absorption"]) * 100.0)))
	lines.append(tr("Yenilenme: %s/sn") % ShieldEnchantDefs._num(float(st["regen"])))
	lines.append(tr("Bekleme: %s") % tr(ShieldEnchantDefs._delay_text(st)))
	return "\n".join(lines)


static func _shield_icon(key: String) -> Texture2D:
	if key == "" or key == ShieldEnchantDefs.STANDART or not ShieldEnchantDefs.ICONS.has(key):
		return null
	if _shield_icon_cache.has(key):
		return _shield_icon_cache[key]
	var result: Texture2D = load(str(ShieldEnchantDefs.ICONS[key])) as Texture2D
	_shield_icon_cache[key] = result
	return result


func _draw() -> void:
	if _key_label != "":
		_draw_ear_plate()
	_draw_weapon_ears()
	if _panel_box:
		draw_style_box(_panel_box, Rect2(Vector2.ZERO, size))
	if tray_frame:
		_draw_tray_cells()
	else:
		_draw_plain_cells()
	_draw_crown()
	if _key_label != "":
		_draw_ear_key()


func _draw_plain_cells() -> void:
	for i in CELLS.size():
		var p: Vector2 = CELLS[i]
		var tex: Texture2D = _icons[i] if i < _icons.size() else null
		PixelIcons.draw_plate(self, Rect2(p, Vector2(SLOT, SLOT)), SLOT_UNDER)
		var ring: Color = _ring if i < _keys.size() else EMPTY_RING
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(36, 2)), ring)
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(2, 36)), ring)
		draw_rect(Rect2(p + Vector2(2, 36), Vector2(36, 2)), ring.darkened(0.25))
		draw_rect(Rect2(p + Vector2(36, 2), Vector2(2, 36)), ring.darkened(0.25))
		if tex:
			draw_texture_rect(tex, Rect2(p + Vector2(4, 4), Vector2(32, 32)), false)
		elif i >= _keys.size():
			PixelIcons.draw_flat(self, PixelIcons.DIAMOND, p + Vector2(15, 15), 2.0, EMPTY_MARK)


func _draw_tray_cells() -> void:
	for i in CELLS.size():
		var p: Vector2 = CELLS[i]
		var tex: Texture2D = _icons[i] if i < _icons.size() else null
		draw_rect(Rect2(p, Vector2(SLOT, SLOT)).grow(-4.0), SLOT_UNDER)
		if tex:
			draw_texture_rect(tex, Rect2(p + Vector2(4, 4), Vector2(32, 32)), false)
		elif i >= _keys.size():
			PixelIcons.draw_flat(self, PixelIcons.DIAMOND, p + Vector2(15, 15), 2.0, EMPTY_MARK)
		HudTrayFrame.draw(self, Rect2(p, Vector2(SLOT, SLOT)), 1.0, _ring if i < _keys.size() else Color(0, 0, 0, 0))


func _crown_px() -> Dictionary:
	var xf: Transform2D = get_global_transform()
	var g: float = UIKit.DOCK_TRAY_GROW
	var top: float = roundf((xf * Vector2(0.0, -g)).y)
	var cx: float = (xf * Vector2((VIS_LEFT + size.x + g) * 0.5, 0.0)).x
	var slot := Rect2(Vector2(roundf(cx - CROWN_PX * 0.5), top + CROWN_SINK - CROWN_PX), Vector2(CROWN_PX, CROWN_PX))
	var ip: float = ICON_PX * CROWN_ICON_K
	var icon := Rect2(slot.position + Vector2.ONE * floorf((CROWN_PX - ip) * 0.5), Vector2(ip, ip))
	return {"slot": slot, "icon": icon}


func _draw_crown() -> void:
	var c: Dictionary = _crown_px()
	var slot: Rect2 = c["slot"]
	var ir: Rect2 = c["icon"]
	var filled: bool = _shield_tex != null
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	draw_rect(slot.grow(-4.0 * CROWN_T), SHIELD_UNDER)
	if filled:
		draw_texture_rect(_shield_tex, ir, false)
	else:
		PixelIcons.draw_flat(self, PixelIcons.SHIELD, ir.position + ((ir.size - Vector2(44, 40)) * 0.5).floor(), 4.0, SHIELD_MARK)
	if _ramp.size() == 5:
		var r: Array = _ramp
		HudTrayFrame.draw_local(self, slot, CROWN_T, Color(0, 0, 0, 0),
			[(r[2] as Color).lerp(r[3], 0.6), (r[3] as Color).lerp(r[4], 0.5), r[2]])
	else:
		HudTrayFrame.draw_local(self, slot, CROWN_T, SHIELD_RING if filled else SHIELD_RING_EMPTY)
	draw_set_transform_matrix(Transform2D.IDENTITY)


static func theme_ramp(key: String) -> Array:
	if key == "" or key == ShieldEnchantDefs.STANDART:
		return []
	return ManaShieldFx.PALETTES.get(ShieldEnchantDefs.effect_key(key), []) as Array


func _key_size() -> Vector2:
	var tw: float = KEY_FONT.get_string_size(_key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS).x
	return Vector2(ceilf(tw) + 18.0, 26.0)


func _ear_px() -> Dictionary:
	var slot: Rect2 = _crown_px()["slot"]
	var l: float = slot.end.x
	var cy: float = slot.get_center().y
	var ks: Vector2 = _key_size()
	var key := Rect2(Vector2(l + 3.0, roundf(cy - ks.y * 0.5)), ks)
	var plate := Rect2(Vector2(l - 12.0, key.position.y - 6.0), Vector2(key.end.x + 6.0 - (l - 12.0), ks.y + 12.0))
	return {"key": key, "plate": plate}


func _draw_ear_plate() -> void:
	var p: Rect2 = _ear_px()["plate"]
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	draw_rect(p, HudTheme.OUTLINE)
	draw_rect(p.grow(-3.0), HudTheme.RIM)
	draw_rect(Rect2(p.position + Vector2(3, 3), Vector2(p.size.x - 6.0, 3.0)), HudTheme.RIM_HI)
	draw_rect(Rect2(p.position.x + 3.0, p.end.y - 6.0, p.size.x - 6.0, 3.0), HudTheme.RIM_LO)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_ear_key() -> void:
	var xf: Transform2D = get_global_transform()
	var kr: Rect2 = _ear_px()["key"]
	var ks: Vector2 = kr.size
	var x: float = kr.position.x
	var y: float = kr.position.y
	var lit: bool = _shield_on and _ramp.size() == 5
	var rim: Color = (_ramp[1] as Color) if lit else HudTheme.RIM_LO
	var fill: Color = (_ramp[1] as Color).lerp(_ramp[2], 0.55) if lit else HudTheme.DOCK_INSET
	draw_set_transform_matrix(xf.affine_inverse())
	draw_rect(Rect2(x, y, ks.x, ks.y), HudTheme.OUTLINE)
	draw_rect(Rect2(x + 3, y + 3, ks.x - 6, ks.y - 6), rim)
	draw_rect(Rect2(x + 3, y + ks.y - 6, ks.x - 6, 3), HudTheme.OUTLINE)
	draw_rect(Rect2(x + 6, y + 6, ks.x - 12, ks.y - 12), fill)
	if lit:
		draw_rect(Rect2(x + 6, y + 6, ks.x - 12, 3), (_ramp[2] as Color).lerp(_ramp[3], 0.35))
	var base := Vector2(x + 9, y + 19)
	draw_string(KEY_FONT, base + Vector2(2, 2), _key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS, HudTheme.OUTLINE)
	draw_string(KEY_FONT, base, _key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS, HudTheme.TEXT if lit else KEY_TEXT_OFF)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _build_icon_fx() -> void:
	_sil_tex = null
	_halo_tex = null
	if _shield_tex == null or _ramp.size() != 5:
		return
	if _fx_cache.has(_shield_key):
		_sil_tex = _fx_cache[_shield_key][0]
		_halo_tex = _fx_cache[_shield_key][1]
		return
	var img: Image = _shield_tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var mask := PackedByteArray()
	mask.resize(w * h)
	var sil := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.35:
				mask[y * w + x] = 1
				sil.set_pixel(x, y, Color.WHITE)
	var halo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if mask[y * w + x] == 1:
				continue
			var best: float = 99.0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var xx: int = x + dx
					var yy: int = y + dy
					if xx >= 0 and yy >= 0 and xx < w and yy < h and mask[yy * w + xx] == 1:
						best = minf(best, sqrt(float(dx * dx + dy * dy)))
			if best <= 3.2:
				var c: Color = _ramp[4] if best <= 1.01 else (_ramp[3] if best <= 2.01 else _ramp[2])
				halo.set_pixel(x, y, Color(c.r, c.g, c.b, 0.5 if best <= 1.01 else (0.28 if best <= 2.01 else 0.12)))
	_sil_tex = ImageTexture.create_from_image(sil)
	_halo_tex = ImageTexture.create_from_image(halo)
	_fx_cache[_shield_key] = [_sil_tex, _halo_tex]


func _ensure_path() -> void:
	var box: Rect2 = _ear_px()["key"]
	if box == _path_box and not _path.is_empty():
		return
	_path_box = box
	_path.clear()
	if box.size.x < 16.0:
		return
	var x0: int = int(box.position.x) + 4
	var x1: int = int(box.end.x) - 5
	var y0: int = int(box.position.y) + 4
	var y1: int = int(box.end.y) - 5
	for x in range(x0, x1 + 1):
		_path.append([Vector2(x, y0), Vector2(0, -1)])
	for y in range(y0 + 1, y1 + 1):
		_path.append([Vector2(x1, y), Vector2(1, 0)])
	for x in range(x1 - 1, x0 - 1, -1):
		_path.append([Vector2(x, y1), Vector2(0, 1)])
	for y in range(y1 - 1, y0, -1):
		_path.append([Vector2(x0, y), Vector2(-1, 0)])


func _glow(k: int, a: float) -> void:
	if a <= 0.01:
		return
	var n_all: int = _path.size()
	var e: Array = _path[((k % n_all) + n_all) % n_all]
	var pos: Vector2 = e[0]
	var n: Vector2 = e[1]
	var pale: Color = _ramp[4]
	var mid: Color = _ramp[3]
	_fx.draw_rect(Rect2(pos, Vector2.ONE), Color(Color.WHITE if a > 0.6 else pale, minf(1.0, a * 0.9)))
	_fx.draw_rect(Rect2(pos + n, Vector2.ONE), Color(pale, minf(1.0, a * 0.55)))
	_fx.draw_rect(Rect2(pos - n, Vector2.ONE), Color(mid, minf(1.0, a * 0.5)))


const COMET_PERIOD := 1.8
func _comet(t: float, amp: float) -> void:
	var n_all: int = _path.size()
	var head: float = fposmod(t / COMET_PERIOD, 1.0) * n_all
	var trail: int = int(n_all * 0.35)
	for k in trail + 1:
		_glow(int(floorf(head)) - k, amp * pow(1.0 - float(k) / (trail + 1), 1.5))


func _draw_fx() -> void:
	if _ramp.size() != 5:
		return
	var t: float = _now()
	var fade: float = 1.0 if _shield_on else 1.0 - (t - _off_since) / FX_FADE_OFF
	if fade <= 0.0:
		return
	_ensure_path()
	if _path.is_empty():
		return
	var since: float = t - _on_since
	var mid: Color = _ramp[3]
	var ir: Rect2 = _crown_px()["icon"]
	var k_amp: float = clampf((since - FX_OPEN) / 0.4, 0.0, 1.0) if _shield_on else fade
	var cyc: float = floorf(t / FX_PERIOD)
	var ts: float = t - cyc * FX_PERIOD
	var light: float = 0.0
	var halo_a: float = 0.0
	if k_amp > 0.0:
		var pulse: float = maxf(0.0, 1.0 - ts / 0.4)
		halo_a = k_amp * (0.25 + 0.6 * pulse)
		light = k_amp * (0.2 + 0.55 * pulse)
	if _shield_on and since < 0.5:
		light = maxf(light, (1.0 - since / 0.5) * 2.0)
	_fx.draw_set_transform_matrix(_fx.get_global_transform().affine_inverse())
	if _halo_tex and halo_a > 0.0:
		_fx.draw_texture_rect(_halo_tex, ir, false, Color(1, 1, 1, halo_a))
	if _sil_tex and light > 0.0:
		_fx.draw_texture_rect(_sil_tex, ir, false, Color(mid, minf(1.0, light * 0.35)))
	if _shield_on and since < 0.4:
		for k in _path.size():
			_glow(k, 1.0 - since / 0.4)
	var c_amp: float = clampf(since / 0.3, 0.0, 1.0) if _shield_on else fade
	if c_amp > 0.0:
		_comet(t, c_amp)
	_fx.draw_set_transform_matrix(Transform2D.IDENTITY)
