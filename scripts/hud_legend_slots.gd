extends Control
const Loc := preload("res://scripts/localization.gd")


const PixelIcons := preload("res://scripts/hud_pixel_icons.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const NUM_FONT: FontFile = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const PANEL_SIZE := Vector2(116, 140)
const WEAPON_EAR_OUT := 49.0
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
			_w_areas[i].tooltip_text = _weapon_tip(key, int(e.get("level", 1)))
		else:
			_w_areas[i].tooltip_text = tr(W_EMPTY_TIP)
	return true


func _weapon_tip(key: String, level: int) -> String:
	return "%s\n%s\n%s" % [WeaponCatalogScript.display_name(key), Loc.t("Seviye %d") % level,
		WeaponCatalogScript.trait_text(key)]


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
	draw_set_transform_matrix(Transform2D.IDENTITY)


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
